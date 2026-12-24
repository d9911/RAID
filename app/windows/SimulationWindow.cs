using System;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;

public sealed class SimulationWindow : Form {
    readonly RaidSimulation model = new RaidSimulation();
    readonly DataGridView disks = new DataGridView(), arrays = new DataGridView();
    readonly ComboBox level = new ComboBox();
    readonly NumericUpDown groups = new NumericUpDown();
    readonly TextBox name = new TextBox(), preview = new TextBox();
    readonly Button create = new Button();
    SimPlan plan;
    bool updating;
    public SimulationWindow() {
        Icon = System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Text = "RAID Panel • СИМУЛЯЦИЯ"; Width=1150; Height=850; MinimumSize=new Size(1000,750);
        Font=new Font("Segoe UI",10); StartPosition=FormStartPosition.CenterScreen;
        var layout=new TableLayoutPanel { Dock=DockStyle.Fill,Padding=new Padding(16),ColumnCount=1,RowCount=6 };
        foreach(int height in new[]{65,45,240,48}) layout.RowStyles.Add(new RowStyle(SizeType.Absolute,height));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent,100)); layout.RowStyles.Add(new RowStyle(SizeType.Absolute,110));
        Controls.Add(layout);
        layout.Controls.Add(new Label { Dock=DockStyle.Fill,Text="СИМУЛЯТОР RAID • 16 виртуальных дисков\nТолько модель в памяти. Закрытие окна сбрасывает сценарий. Контроллер и реальные диски не используются.",ForeColor=Color.DarkGreen,Font=new Font("Segoe UI",11,FontStyle.Bold) },0,0);
        var options=new FlowLayoutPanel { Dock=DockStyle.Fill };
        name.Text="array1"; name.Width=130;
        level.DropDownStyle=ComboBoxStyle.DropDownList; level.Items.AddRange(new object[]{"0","1","5","6","10","50","60"}); level.SelectedIndex=1; level.Width=65;
        groups.Minimum=2; groups.Maximum=8; groups.Value=2; groups.Width=55; groups.Enabled=false;
        options.Controls.Add(new Label { Text="Имя",AutoSize=true,Padding=new Padding(0,5,0,0) }); options.Controls.Add(name);
        options.Controls.Add(new Label { Text="RAID",AutoSize=true,Padding=new Padding(10,5,0,0) }); options.Controls.Add(level);
        options.Controls.Add(new Label { Text="Группы RAID50/60",AutoSize=true,Padding=new Padding(10,5,0,0) }); options.Controls.Add(groups);
        layout.Controls.Add(options,0,1);
        ConfigureGrid(disks); disks.ReadOnly=false;
        disks.Columns.Add(new DataGridViewCheckBoxColumn { Name="pick",HeaderText="В план",FillWeight=50 });
        foreach(string title in new[]{"Диск","Размер, ГиБ","Состояние","Массив"}) disks.Columns.Add(title,title);
        foreach(DataGridViewColumn col in disks.Columns) col.SortMode=DataGridViewColumnSortMode.NotSortable;
        foreach(DataGridViewColumn col in disks.Columns) col.ReadOnly=col.Index!=0 && col.Index!=2;
        disks.CurrentCellDirtyStateChanged+=delegate { if(disks.IsCurrentCellDirty) disks.CommitEdit(DataGridViewDataErrorContexts.Commit); };
        disks.CellValueChanged+=delegate { if(!updating) InvalidatePlan(); };
        disks.CellValidating+=delegate(object sender,DataGridViewCellValidatingEventArgs e) {
            if(e.ColumnIndex!=2 || updating) return;
            long size;
            if(model.Disks[e.RowIndex].ArrayName!=null || !long.TryParse(Convert.ToString(e.FormattedValue),out size) || size<1 || size>1000000) {
                e.Cancel=true; disks.Rows[e.RowIndex].ErrorText="Свободный диск: целое число от 1 до 1000000 ГиБ.";
            } else disks.Rows[e.RowIndex].ErrorText="";
        };
        layout.Controls.Add(disks,0,2);
        var actions=new FlowLayoutPanel { Dock=DockStyle.Fill };
        AddButton(actions,"Выбрать свободные",delegate { foreach(DataGridViewRow row in disks.Rows) row.Cells[0].Value=model.Disks[row.Index].ArrayName==null; });
        AddButton(actions,"Снять выбор",delegate { foreach(DataGridViewRow row in disks.Rows) row.Cells[0].Value=false; });
        AddButton(actions,"Рассчитать план",delegate { Attempt(BuildPlan); });
        create.Text="Создать в симуляции"; create.AutoSize=true; create.Enabled=false;
        create.Click+=delegate { Attempt(delegate {
            if(plan==null) throw new InvalidOperationException("Сначала рассчитайте план.");
            if(MessageBox.Show(plan.Summary(),"Создать виртуальный массив?",MessageBoxButtons.OKCancel,MessageBoxIcon.Information)!=DialogResult.OK) return;
            model.Create(plan); name.Text="array"+(model.Arrays.Count+1); RefreshTables(); InvalidatePlan();
        }); }; actions.Controls.Add(create); layout.Controls.Add(actions,0,3);
        preview.Multiline=true; preview.ReadOnly=true; preview.ScrollBars=ScrollBars.Vertical; preview.Dock=DockStyle.Fill;
        preview.Text="Отметьте диски галочками и рассчитайте план. Размер свободного диска можно изменить.\r\nRAID10: соседние выбранные слоты образуют зеркальные пары. RAID50/60: группы идут подряд по возрастанию слотов.\r\nВосстановление мгновенно меняет модель; чтение и запись блоков не эмулируются.";
        layout.Controls.Add(preview,0,4);
        ConfigureGrid(arrays); foreach(string col in new[]{"Массив","RAID","ГиБ (расчёт)","Состояние","Слоты"}) arrays.Columns.Add(col,col);
        var result=new TabControl { Dock=DockStyle.Fill }; var page=new TabPage("Виртуальные массивы"); page.Controls.Add(arrays); result.TabPages.Add(page); layout.Controls.Add(result,0,5);
        var menu=new ContextMenuStrip();
        menu.Items.Add("Имитировать отказ этого диска",null,delegate { Attempt(delegate { model.Fail(CurrentSlot()); RefreshTables(); InvalidatePlan(); }); });
        menu.Items.Add("Заменить и восстановить этот диск",null,delegate { Attempt(delegate { model.Rebuild(CurrentSlot()); RefreshTables(); InvalidatePlan(); }); });
        disks.ContextMenuStrip=menu;
        disks.CellMouseDown+=delegate(object sender,DataGridViewCellMouseEventArgs e) { if(e.Button==MouseButtons.Right && e.RowIndex>=0) disks.CurrentCell=disks.Rows[e.RowIndex].Cells[1]; };
        name.TextChanged+=delegate { InvalidatePlan(); }; groups.ValueChanged+=delegate { InvalidatePlan(); };
        level.SelectedIndexChanged+=delegate { groups.Enabled=level.Text=="50"||level.Text=="60"; InvalidatePlan(); };
        RefreshTables();
        var hint=new ToolTip(); hint.SetToolTip(disks,"Правый клик по диску массива: отказ или замена с восстановлением.");
    }
    static void ConfigureGrid(DataGridView grid) {
        grid.Dock=DockStyle.Fill; grid.ReadOnly=true; grid.AllowUserToAddRows=false; grid.AllowUserToDeleteRows=false;
        grid.AllowUserToOrderColumns=false; grid.RowHeadersVisible=false; grid.AutoSizeColumnsMode=DataGridViewAutoSizeColumnsMode.Fill;
        grid.SelectionMode=DataGridViewSelectionMode.FullRowSelect; grid.MultiSelect=false;
    }
    static void AddButton(FlowLayoutPanel panel,string text,Action action) { var b=new Button { Text=text,AutoSize=true }; b.Click+=delegate { action(); }; panel.Controls.Add(b); }
    void Attempt(Action action) { try { action(); } catch(Exception ex) { MessageBox.Show(ex.Message,"Симулятор",MessageBoxButtons.OK,MessageBoxIcon.Warning); } }
    void InvalidatePlan() { plan=null; create.Enabled=false; }
    int CurrentSlot() { if(disks.CurrentRow==null) throw new InvalidOperationException("Выберите строку диска."); return disks.CurrentRow.Index; }
    void BuildPlan() {
        InvalidatePlan();
        if(!disks.EndEdit()) throw new InvalidOperationException("Исправьте размер диска.");
        foreach(DataGridViewRow row in disks.Rows) if(model.Disks[row.Index].ArrayName==null) model.Disks[row.Index].SizeGiB=Convert.ToInt64(row.Cells[2].Value);
        plan=model.Plan(name.Text,level.Text,(int)groups.Value,disks.Rows.Cast<DataGridViewRow>().Where(r=>Convert.ToBoolean(r.Cells[0].Value)).Select(r=>r.Index));
        preview.Text=plan.Summary()+"\r\n\r\nПравый клик по диску массива: отказ / замена и восстановление."; create.Enabled=true;
    }
    void RefreshTables() {
        updating=true;
        disks.Rows.Clear(); foreach(var d in model.Disks) { int i=disks.Rows.Add(false,"SIM-"+d.Slot.ToString("D2"),d.SizeGiB,d.State,d.ArrayName??"—"); disks.Rows[i].Cells[2].ReadOnly=d.ArrayName!=null; }
        arrays.Rows.Clear(); foreach(var a in model.Arrays) arrays.Rows.Add(a.Plan.Name,a.Plan.Level,a.Plan.UsableGiB,a.Status(),string.Join(", ",a.Plan.Slots));
        updating=false;
    }
    public void PreviewScenario() {
        model.Create(model.Plan("demo-mirror","1",1,new[]{0,1})); model.Fail(0); RefreshTables();
        disks.Rows[2].Cells[0].Value=true; disks.Rows[3].Cells[0].Value=true; BuildPlan();
        if(plan.UsableGiB!=100 || !create.Enabled) throw new Exception("UI plan failed");
        name.Text="second-array";
        if(create.Enabled || plan!=null) throw new Exception("UI stale plan enabled");
        preview.Text="СИМУЛЯЦИЯ: создано зеркало SIM-00 + SIM-01, затем отказал SIM-00.\r\nМассив деградирован, данные остаются на SIM-01, резервной копии внутри массива уже нет.\r\nПравый клик по SIM-00 → заменить и восстановить. Реальные диски не используются.";
    }
}
