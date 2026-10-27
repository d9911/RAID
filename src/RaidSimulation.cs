using System;
using System.Collections.Generic;
using System.Linq;
using System.Text.RegularExpressions;

// Pure synthetic model. No Process, device handle, file-system format or ARCCONF calls.
public sealed class SimDisk {
    public int Slot;
    public long SizeGiB;
    public string State = "Готов";
    public string ArrayName;
}
public sealed class SimPlan {
    public string Name, Level;
    public int Legs;
    public int[] Slots;
    public long UsableGiB;
    public long SmallestGiB;
    public long UnusedGiB;
    public string Summary() {
        return "СИМУЛЯЦИЯ • без изменения физических дисков\r\n\r\n" +
            "Массив: " + Name + "\r\nRAID: " + Level + "\r\nДиски: " + string.Join(", ",Slots.Select(s=>"SIM-"+s.ToString("D2"))) +
            "\r\nГрупп: " + Legs + "\r\nМинимальный диск: " + SmallestGiB + " ГиБ\r\n" +
            "Расчётная ёмкость: " + UsableGiB + " ГиБ до метаданных и файловой системы\r\n" +
            "Не используется из-за разницы размеров: " + UnusedGiB + " ГиБ\r\n\r\n" +
            "Будут созданы только записи симулятора в памяти. Разделы, форматирование, SMB и RAID-контроллер не изменяются.";
    }
}
public sealed class SimArray {
    public SimPlan Plan;
    public HashSet<int> Failed = new HashSet<int>();
    public string Status() {
        if (Failed.Count == 0) return "Исправен";
        bool survives = false;
        switch (Plan.Level) {
            case "0": survives = false; break;
            case "1": survives = Failed.Count < Plan.Slots.Length; break;
            case "5": survives = Failed.Count <= 1; break;
            case "6": survives = Failed.Count <= 2; break;
            case "10": survives = Enumerable.Range(0,Plan.Slots.Length/2).All(i=>!(Failed.Contains(Plan.Slots[i*2]) && Failed.Contains(Plan.Slots[i*2+1]))); break;
            case "50":
            case "60":
                int width = Plan.Slots.Length/Plan.Legs;
                int tolerance = Plan.Level == "50" ? 1 : 2;
                survives = Enumerable.Range(0,Plan.Legs).All(g=>Plan.Slots.Skip(g*width).Take(width).Count(s=>Failed.Contains(s)) <= tolerance);
                break;
        }
        return survives ? "Деградирован" : "Отказ";
    }
}
public sealed class RaidSimulation {
    public readonly List<SimDisk> Disks = new List<SimDisk>();
    public readonly List<SimArray> Arrays = new List<SimArray>();
    public RaidSimulation() { for (int i=0;i<16;i++) Disks.Add(new SimDisk { Slot=i,SizeGiB=100 }); }
    public SimPlan Plan(string name,string level,int legs,IEnumerable<int> selected) {
        if (!Regex.IsMatch(name ?? "",@"^[A-Za-z0-9][A-Za-z0-9_-]{0,31}$")) throw new ArgumentException("Имя: 1–32 латинские буквы, цифры, _ или -.");
        if (Arrays.Any(a=>string.Equals(a.Plan.Name,name,StringComparison.OrdinalIgnoreCase))) throw new ArgumentException("Массив с таким именем уже есть.");
        var slots=selected.OrderBy(s=>s).ToArray();
        if (slots.Length == 0 || slots.Distinct().Count() != slots.Length) throw new ArgumentException("Выберите разные тестовые диски.");
        var disks=slots.Select(slot=>Disks.SingleOrDefault(d=>d.Slot==slot)).ToArray();
        if (disks.Any(d=>d==null || d.ArrayName!=null || d.State!="Готов" || d.SizeGiB<1)) throw new ArgumentException("Выбран отсутствующий, занятый или неисправный диск.");
        int n=disks.Length, data;
        switch (level) {
            case "0": data=n; break;
            case "1": if(n!=2) throw new ArgumentException("В этой версии RAID1 — ровно 2 диска."); data=1; break;
            case "5": if(n<3) throw new ArgumentException("RAID5: минимум 3 диска."); data=n-1; break;
            case "6": if(n<4) throw new ArgumentException("RAID6: минимум 4 диска."); data=n-2; break;
            case "10": if(n<4 || n%2!=0) throw new ArgumentException("RAID10: минимум 4 диска, чётное количество."); data=n/2; break;
            case "50":
            case "60":
                int minWidth=level=="50"?3:4, parity=level=="50"?1:2;
                if(legs<2 || n%legs!=0 || n/legs<minWidth) throw new ArgumentException("RAID"+level+": минимум 2 одинаковые группы по "+minWidth+" диска.");
                data=n-legs*parity; break;
            default: throw new ArgumentException("Неизвестный уровень RAID.");
        }
        if (level!="50" && level!="60") legs=level=="10" ? n/2 : 1;
        long min=disks.Min(d=>d.SizeGiB);
        return new SimPlan { Name=name,Level=level,Legs=legs,Slots=slots,SmallestGiB=min,UsableGiB=checked(min*data),UnusedGiB=checked(disks.Sum(d=>d.SizeGiB)-min*n) };
    }
    public SimArray Create(SimPlan previous) {
        // Revalidate the selected inventory at execution, never trust an old preview.
        var current=Plan(previous.Name,previous.Level,previous.Legs,previous.Slots);
        if(current.SmallestGiB!=previous.SmallestGiB || current.UsableGiB!=previous.UsableGiB || current.UnusedGiB!=previous.UnusedGiB) throw new InvalidOperationException("Состав дисков изменился. Постройте план заново.");
        var array=new SimArray { Plan=current }; Arrays.Add(array);
        foreach(var d in Disks.Where(d=>current.Slots.Contains(d.Slot))) { d.ArrayName=current.Name; d.State="В массиве"; }
        return array;
    }
    public void Fail(int slot) {
        var disk=Disks.Single(d=>d.Slot==slot);
        if(disk.ArrayName==null || disk.State=="Отказ") throw new InvalidOperationException("Выберите исправный диск массива.");
        disk.State="Отказ"; Arrays.Single(a=>a.Plan.Name==disk.ArrayName).Failed.Add(slot);
    }
    public void Rebuild(int slot) {
        var disk=Disks.Single(d=>d.Slot==slot);
        if(disk.State!="Отказ" || disk.ArrayName==null) throw new InvalidOperationException("Выберите отказавший диск.");
        var array=Arrays.Single(a=>a.Plan.Name==disk.ArrayName);
        if(array.Status()=="Отказ") throw new InvalidOperationException("Массив отказал: симулятор не может восстановить потерянные данные.");
        array.Failed.Remove(slot); disk.State="В массиве";
    }
    public static void SelfTest() {
        var sim=new RaidSimulation();
        string[] levels={"0","1","5","6","10","50","60"};
        int[] counts={1,2,3,4,4,6,8}; long[] sizes={100,100,200,200,200,400,400};
        for(int i=0;i<levels.Length;i++) if(sim.Plan("test",levels[i],2,Enumerable.Range(0,counts[i])).UsableGiB!=sizes[i]) throw new Exception("Capacity check failed: "+levels[i]);
        bool blocked=false; try{sim.Plan("bad","1",2,new[]{0,0});}catch(ArgumentException){blocked=true;} if(!blocked)throw new Exception("Duplicate disk accepted");
        var plan=sim.Plan("mirror","1",1,new[]{0,1}); sim.Create(plan); sim.Fail(0);
        if(sim.Arrays[0].Status()!="Деградирован")throw new Exception("Mirror failure status");
        sim.Rebuild(0); if(sim.Arrays[0].Status()!="Исправен")throw new Exception("Mirror rebuild status");
        sim.Fail(0);sim.Fail(1);blocked=false;try{sim.Rebuild(0);}catch(InvalidOperationException){blocked=true;}if(!blocked)throw new Exception("Lost mirror was revived");
        var stale=new RaidSimulation();var p=stale.Plan("stale","1",1,new[]{0,1});stale.Disks[0].SizeGiB=50;
        blocked=false;try{stale.Create(p);}catch(InvalidOperationException){blocked=true;}if(!blocked)throw new Exception("Stale plan accepted");
        var nested=new RaidSimulation();nested.Create(nested.Plan("nested","60",2,Enumerable.Range(0,8)));nested.Fail(0);nested.Fail(1);
        if(nested.Arrays[0].Status()!="Деградирован")throw new Exception("RAID60 group tolerance");nested.Fail(2);
        if(nested.Arrays[0].Status()!="Отказ")throw new Exception("RAID60 group loss");
        var pairs=new RaidSimulation();pairs.Create(pairs.Plan("pairs","10",2,Enumerable.Range(0,4)));pairs.Fail(0);pairs.Fail(2);
        if(pairs.Arrays[0].Status()!="Деградирован")throw new Exception("RAID10 separate pairs");pairs.Fail(1);
        if(pairs.Arrays[0].Status()!="Отказ")throw new Exception("RAID10 pair loss");
        blocked=false;try{pairs.Plan("used","1",1,new[]{2,3});}catch(ArgumentException){blocked=true;}if(!blocked)throw new Exception("Occupied disks accepted");
        blocked=false;try{new RaidSimulation().Plan("bad","50",2,Enumerable.Range(0,5));}catch(ArgumentException){blocked=true;}if(!blocked)throw new Exception("Invalid group accepted");
        var mixed=new RaidSimulation();mixed.Disks[1].SizeGiB=200;var mp=mixed.Plan("mixed","1",1,new[]{0,1});
        if(mp.UsableGiB!=100 || mp.UnusedGiB!=100)throw new Exception("Mixed size accounting");
    }
}
