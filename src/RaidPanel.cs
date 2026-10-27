using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;

public sealed class Snapshot {
    public readonly Dictionary<string,string> Fields = new Dictionary<string,string>();
    public readonly List<string[]> Lanes = new List<string[]>();
    public readonly Dictionary<string,string> Telemetry = new Dictionary<string,string>();
    public string Raw;
    public bool NoDisks;
    public static Snapshot Parse(string text) {
        if (!Regex.IsMatch(text, @"Controllers found:\s*[1-9]"))
            throw new InvalidDataException("ARCCONF не обнаружил контроллер. Проверьте драйвер и права администратора.");
        if (!text.Contains("Command completed successfully."))
            throw new InvalidDataException("ARCCONF вернул неполный ответ или ошибку. Данные не обновлены.");
        var s = new Snapshot(); s.Raw = text;
        s.NoDisks = text.Contains("No physical drives attached");
        string connector = null, lane = null, device = null, channel = null;
        bool connectorSection = false;
        string section = "controller";
        foreach (var line in text.Split('\n')) {
            string heading = line.Trim();
            if (heading == "Controller Cache Backup Unit Information") section = "backup";
            if (heading == "Supercap Information") section = "supercap";
            if (heading == "Connector information" || heading == "Logical device information" || heading == "Physical Device information") section = "other";
            var pair = Regex.Match(line, @"^\s*([^:]+?)\s+:\s*(.*?)\s*$");
            if (pair.Success) {
                string sensorKey = pair.Groups[1].Value.Trim(), sensorValue = pair.Groups[2].Value.Trim();
                if (section == "controller" && sensorKey == "Temperature") s.Telemetry["controller_temperature"] = sensorValue;
                if (section == "supercap" && sensorKey == "Current Temperature") s.Telemetry["supercap_temperature"] = sensorValue;
                if (section == "supercap" && sensorKey == "Threshold Temperature") s.Telemetry["supercap_threshold"] = sensorValue;
                if (section == "backup" || section == "supercap") {
                    foreach (string allowed in new [] { "Overall Backup Unit Status", "Backup Unit Type", "Supercap Status", "Non-Volatile Storage Status", "Health", "Charge Level", "Voltage(Present/Max)", "Learn Status" })
                        if (sensorKey == allowed) s.Telemetry[sensorKey] = sensorValue;
                }
            }
            if (pair.Success && !s.Fields.ContainsKey(pair.Groups[1].Value.Trim()))
                s.Fields[pair.Groups[1].Value.Trim()] = pair.Groups[2].Value.Trim();
            var c = Regex.Match(line, @"^\s*Connector #(\d+)\s*$");
            if (c.Success) { connector = c.Groups[1].Value; connectorSection = true; }
            if (line.Trim() == "Logical device information") connectorSection = false;
            if (!connectorSection) continue;
            var l = Regex.Match(line, @"^\s*Lane #(\d+)\s*$");
            if (l.Success) { lane = l.Groups[1].Value; device = null; channel = null; }
            if (!pair.Success) continue;
            string key = pair.Groups[1].Value.Trim(), value = pair.Groups[2].Value.Trim();
            if (key == "Channel ID") channel = value;
            if (key == "Device ID") device = value;
            if (key == "PHY Identifier" && connector != null && lane != null && device != null)
                s.Lanes.Add(new [] { "CN" + connector, lane, channel ?? "?", device, value });
        }
        return s;
    }
    public string Get(string key) { string value; return Fields.TryGetValue(key, out value) ? value : "Нет данных"; }
    public string Sensor(string key) { string value; return Telemetry.TryGetValue(key,out value) ? value : "Нет данных"; }
}

public sealed class PanelWindow : Form {
    static readonly Color Back = Color.FromArgb(19,24,33), Card = Color.FromArgb(29,37,49);
    readonly Button refresh = new Button();
    readonly Label state = new Label(), metrics = new Label(), note = new Label();
    readonly DataGridView lanes = new DataGridView(), devices = new DataGridView(), sensors = new DataGridView();
    readonly TextBox raw = new TextBox();
    readonly string backend;
    DateTime lastRead = DateTime.MinValue;
    bool busy;
    public PanelWindow(string backendPath) {
        backend = backendPath;
        Icon = System.Drawing.Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Text = "Adaptec • RAID Panel"; Width = 1150; Height = 850; MinimumSize = new Size(950,720);
        BackColor = Back; ForeColor = Color.WhiteSmoke; Font = new Font("Segoe UI", 11);
        StartPosition = FormStartPosition.CenterScreen;
        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(24), ColumnCount = 1, RowCount = 6 };
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute,48));
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute,46));
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute,110));
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute,52));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent,100));
        layout.RowStyles.Add(new RowStyle(SizeType.Absolute,34));
        Controls.Add(layout);
        layout.Controls.Add(new Label { Text = "ADAPTEC  /  RAID PANEL", Dock = DockStyle.Fill, Font = new Font("Segoe UI",20,FontStyle.Bold) },0,0);
        state.Text = "Готов к чтению контроллера"; state.Dock = DockStyle.Fill; state.ForeColor = Color.FromArgb(112,215,194);
        layout.Controls.Add(state,0,1);
        metrics.Text = "Состояние • температура • режим • прошивка"; metrics.Dock = DockStyle.Fill; metrics.BackColor = Card; metrics.Padding = new Padding(12);
        layout.Controls.Add(metrics,0,2);
        var actions = new FlowLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(0,8,0,0) };
        refresh.Text = "Прочитать состояние"; refresh.AutoSize = true; refresh.FlatStyle = FlatStyle.Flat;
        refresh.BackColor = Color.FromArgb(40,93,80); refresh.Click += async delegate { await RefreshData(); };
        actions.Controls.Add(refresh);
        var simulation = new Button { Text = "Симулятор RAID", AutoSize = true };
        simulation.Click += delegate { new SimulationWindow().Show(); }; actions.Controls.Add(simulation);
        actions.Controls.Add(new Label { Text = "Только чтение • без входа maxView", AutoSize = true, Padding = new Padding(16,6,0,0) });
        layout.Controls.Add(actions,0,3);
        var tabs = new TabControl { Dock = DockStyle.Fill };
        AddGridTab(tabs,"Датчики / защита кэша",sensors,new [] { "Узел", "Параметр", "Значение", "Порог устройства" });
        AddGridTab(tabs,"16 линий / 4 разъёма",lanes,new [] { "Разъём", "Линия", "Канал", "Device ID", "PHY" });
        AddGridTab(tabs,"Параметры",devices,new [] { "Параметр", "Значение" });
        raw.Multiline = true; raw.ReadOnly = true; raw.ScrollBars = ScrollBars.Both; raw.WordWrap = false; raw.Dock = DockStyle.Fill;
        raw.Font = new Font("Consolas",10); raw.BackColor = Card; raw.ForeColor = Color.WhiteSmoke;
        var rawTab = new TabPage("Полный ответ ARCCONF"); rawTab.Controls.Add(raw); tabs.TabPages.Add(rawTab);
        layout.Controls.Add(tabs,0,4);
        note.Text = "Автоопрос отключён. Изменение массивов и прошивки в этой версии не реализовано."; note.Dock = DockStyle.Fill; note.Font = new Font("Segoe UI",9);
        layout.Controls.Add(note,0,5);
    }
    static void AddGridTab(TabControl tabs,string title,DataGridView grid,string[] names) {
        var page = new TabPage(title); page.BackColor = Card;
        grid.Dock = DockStyle.Fill; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.AllowUserToDeleteRows = false;
        grid.RowHeadersVisible = false; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
        grid.BackgroundColor = Card; grid.BorderStyle = BorderStyle.None;
        grid.DefaultCellStyle.BackColor = Card; grid.DefaultCellStyle.ForeColor = Color.WhiteSmoke;
        grid.DefaultCellStyle.SelectionBackColor = Color.FromArgb(40,93,80);
        grid.ColumnHeadersDefaultCellStyle.BackColor = Back; grid.ColumnHeadersDefaultCellStyle.ForeColor = Color.WhiteSmoke;
        grid.EnableHeadersVisualStyles = false; grid.RowTemplate.Height = 29;
        foreach (var name in names) grid.Columns.Add(name,name);
        page.Controls.Add(grid); tabs.TabPages.Add(page);
    }
    public void Display(Snapshot s, bool live = false) {
        state.Text = s.Get("Controller Model") + "  •  " + s.Get("Controller Status");
        metrics.Text = "Контроллер: " + s.Sensor("controller_temperature") + "     AFM / суперконденсатор: " + s.Sensor("supercap_temperature") +
            "\nПрошивка: " + s.Get("Firmware") + "     Драйвер: " + s.Get("Driver") + "     Лимит PHY: " + s.Get("Global Max SAS Phy Link Rate") +
            "\n" + (live ? "Ручное чтение: " + DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") : "Сохранённый отчёт • время измерения не установлено • не текущая температура");
        sensors.Rows.Clear();
        sensors.Rows.Add("Контроллер", "Температура (ARCCONF)",s.Sensor("controller_temperature"),"Не сообщён");
        sensors.Rows.Add("AFM / суперконденсатор", "Температура",s.Sensor("supercap_temperature"),s.Sensor("supercap_threshold"));
        string[] sensorKeys = { "Backup Unit Type", "Overall Backup Unit Status", "Supercap Status", "Non-Volatile Storage Status", "Health", "Charge Level", "Voltage(Present/Max)", "Learn Status" };
        string[] sensorLabels = { "Тип модуля", "Состояние модуля", "Состояние суперконденсатора", "Состояние flash-защиты", "Ресурс суперконденсатора", "Уровень заряда", "Напряжение: текущее / максимум", "Обучение / калибровка" };
        for (int i = 0; i < sensorKeys.Length; i++) sensors.Rows.Add("Защита кэша",sensorLabels[i],s.Sensor(sensorKeys[i]),"—");
        lanes.Rows.Clear(); foreach (var row in s.Lanes) lanes.Rows.Add(row);
        devices.Rows.Clear(); foreach (var field in s.Fields) devices.Rows.Add(field.Key,field.Value);
        raw.Text = s.Raw.Replace("\r\n","\n").Replace("\n",Environment.NewLine);
        note.Text = s.NoDisks ? "В ответе контроллера физических дисков нет. Температуры дисков недоступны; линии показаны отдельно." :
            "Устройства и массивы: см. полный ответ ARCCONF. Таблица линий не определяет наличие диска.";
    }
    async Task RefreshData() {
        if (busy) return;
        if (DateTime.UtcNow - lastRead < TimeSpan.FromMinutes(15)) {
            MessageBox.Show("Повторное чтение доступно через 15 минут. Частые сканирования старых Adaptec нежелательны.",Text); return;
        }
        busy = true; refresh.Enabled = false; state.Text = "Чтение контроллера…";
        try {
            lastRead = DateTime.UtcNow;
            string output = await Task.Run(() => ReadController(backend));
            if (!IsDisposed) { Display(Snapshot.Parse(output),true); state.Text += "  •  " + DateTime.Now.ToString("HH:mm:ss"); }
        } catch (Exception ex) {
            if (!IsDisposed) { state.Text = "Не удалось обновить данные • прежние показания не актуальны"; raw.Text = ex.Message; }
        } finally { busy = false; if (!IsDisposed) refresh.Enabled = true; }
    }
    static string ReadController(string executable) {
        if (!File.Exists(executable)) throw new FileNotFoundException("Нет официального ARCCONF рядом с панелью. Сохраняйте папку комплекта целиком.");
        var info = new ProcessStartInfo(executable,"getconfig 1") { UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardOutput = true, RedirectStandardError = true, WorkingDirectory = Path.GetDirectoryName(executable) };
        using (var process = Process.Start(info)) {
            Task<string> stdout = process.StandardOutput.ReadToEndAsync(), stderr = process.StandardError.ReadToEndAsync();
            if (!process.WaitForExit(30000)) { process.Kill(); throw new TimeoutException("ARCCONF не ответил за 30 секунд."); }
            Task.WaitAll(stdout,stderr);
            if (process.ExitCode != 0) throw new InvalidOperationException(stdout.Result + "\n" + stderr.Result);
            return stdout.Result;
        }
    }
    [STAThread] public static int Main(string[] args) {
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        if (args.Length > 0 && args[0] == "--simulate") { Application.Run(new SimulationWindow()); return 0; }
        if (args.Length == 2 && args[0] == "--check-simulation") {
            RaidSimulation.SelfTest();
            using (var window = new SimulationWindow()) {
                window.PreviewScenario(); window.Show(); Application.DoEvents();
                using (var bitmap = new Bitmap(window.Width,window.Height)) { window.DrawToBitmap(bitmap,new Rectangle(0,0,bitmap.Width,bitmap.Height)); bitmap.Save(args[1]); }
            }
            return 0;
        }
        if (args.Length >= 2 && args[0] == "--check") {
            var snapshot = Snapshot.Parse(File.ReadAllText(args[1]));
            if (snapshot.Lanes.Count != 16 || snapshot.Get("Controller Status") != "Optimal" || !snapshot.NoDisks) return 2;
            if (snapshot.Sensor("controller_temperature") != "40 C/ 104 F (Normal)" || snapshot.Sensor("supercap_temperature") != "42 deg C" || snapshot.Sensor("supercap_threshold") != "55 deg C") return 5;
            var absent = Snapshot.Parse("Controllers found: 1\nController Status : Optimal\nPhysical Device information\nTemperature : 70 C\nCurrent Temperature : 80 deg C\nCommand completed successfully.");
            if (absent.Sensor("controller_temperature") != "Нет данных" || absent.Sensor("supercap_temperature") != "Нет данных") return 6;
            try { Snapshot.Parse("Controllers found: 0\nCommand completed successfully."); return 3; } catch (InvalidDataException) { }
            try { Snapshot.Parse("Controllers found: 1\nController Status : Optimal"); return 4; } catch (InvalidDataException) { }
            if (args.Length == 3) {
                using (var preview = new PanelWindow("")) {
                    preview.Display(snapshot); preview.Show(); Application.DoEvents();
                    using (var bitmap = new Bitmap(preview.Width,preview.Height)) { preview.DrawToBitmap(bitmap,new Rectangle(0,0,bitmap.Width,bitmap.Height)); bitmap.Save(args[2]); }
                }
            }
            return 0;
        }
        string backend = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"..", "vendor", "arcconf", "arcconf.exe"));
        if (!File.Exists(backend))
            backend = Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"..", "Common", "ARCCONF-3.07.23980", "windows_x64", "cmdline", "arcconf.exe"));
        bool created;
        using (var mutex = new System.Threading.Mutex(true,"Local\\AdaptecRaidPanelRead",out created)) {
            if (!created) { MessageBox.Show("Панель уже открыта."); return 0; }
            Application.Run(new PanelWindow(backend));
        }
        return 0;
    }
}
