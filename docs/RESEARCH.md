# Проверенные решения и источники — 26.10.2026

## Что можно взять за ориентир

1. Thomas-Krenn check_adaptec_raid — открытый Perl Nagios/Icinga plugin,
   GPL-3.0-or-later. Использует ARCCONF GETVERSION/GETCONFIG для controller,
   physical/logical drives и backup unit. Это мониторинг, не современный GUI/NAS.
   https://github.com/thomas-krenn/check_adaptec_raid
2. Netdata Adaptec RAID collector — Linux/BSD, ARCCONF через ограниченный ndsudo
   helper. Подтверждает пользу отдельного привилегированного слоя. Наша базовая
   версия не требует Netdata, веб-сервера или отправки метрик.
   https://learn.netdata.cloud/docs/collecting-metrics/collectors/storage-and-filesystems/adaptec-raid
3. Официальная Series 8 спецификация — 16 портов модели, 4 SFF-8643,
   RAID 0/1/1E/5/6/10/50/60 и 12 Gb/s SAS. Capability не равна тесту текущей конфигурации.
   https://storage.microsemi.com/nr/pdfs/series8_ds.pdf
4. TrueNAS Hardware Guide — предпочитать HBA/direct disk visibility для ZFS;
   аппаратные RAID-карты могут скрывать serial/SMART и добавлять риски кэширования.
   https://www.truenas.com/docs/scale/gettingstarted/scalehardwareguide/
5. Proxmox PCI Passthrough — устройство передаётся одному гостю; IOMMU и
   доступность хоста требуют отдельной проверки. Не выполнять команды статьи
   без адаптации и проверки зависимостей хоста.
   https://pve.proxmox.com/wiki/PCI_Passthrough
6. Thomas-Krenn о Controllers found 0 — частые/параллельные GETCONFIG могут
   вызывать проблемы на отдельных старых комбинациях. Рекомендация 15 минут
   применена как консервативное ограничение текущей панели, не универсальный SLA.
   https://www.thomas-krenn.com/de/wiki/Adaptec_arcconf_meldet_Controllers_found_0

Прямой публичный drop-in replacement всего maxView именно для ASR81605ZQ с
современным Windows+Ubuntu GUI выполненным поиском не найден. Это не доказательство,
что такого проекта нигде не существует. Не копировали код найденных проектов.

## Лицензионное наблюдение

Прочитан локальный app/windows/vendor/arcconf/License.txt. Он ограничивает передачу копий,
публичное размещение и модификацию закрытого ПО. Для public release не включать
vendor binaries; пользователь получает официальный пакет отдельно.
