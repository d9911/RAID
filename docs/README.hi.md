<div align="center">

# RAID Panel

**देखें कि आपका Adaptec कंट्रोलर क्या रिपोर्ट करता है। किसी डिस्क को जोखिम में डाले बिना RAID का अभ्यास करें।**

एक रीड-ओनली Windows पैनल, 16-डिस्क सिम्युलेटर और एक ऑफ़लाइन कमांड-लाइन टूल।

[English](../README.md) · [Русский](README.ru.md) · [Español](README.es.md) · [Português](README.pt.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · [中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [हिन्दी](README.hi.md) · [Українська](README.uk.md)

[![License MIT](https://img.shields.io/badge/License-MIT-22A669)](../LICENSE)
![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4)

</div>

| सिम्युलेटर: एक विफल डिस्क वाला मिरर | पैनल: तापमान और कैश सुरक्षा |
| --- | --- |
| ![RAID सिम्युलेटर](images/simulator.png) | ![डायग्नोस्टिक पैनल](images/panel.png) |

विंडो अभी रूसी में हैं। पैनल लाइव रीडिंग नहीं, बल्कि सहेजी गई रिपोर्ट दिखाता है।

## इसमें क्या है

| 🧪 सिम्युलेटर | 🩺 पैनल | ⌨️ raidctl |
| --- | --- | --- |
| 16 वर्चुअल डिस्क से ऐरे बनाएं, उन्हें तोड़ें और पुनर्प्राप्त करें। सब कुछ मेमोरी में रहता है। | किसी Adaptec कंट्रोलर की स्थिति, तापमान, फ़र्मवेयर और 16 लेन पढ़ता है। कुछ नहीं बदलता। | सहेजी गई कंट्रोलर रिपोर्ट को JSON में बदलता है और स्नैपशॉट रखता है। ऑफ़लाइन काम करता है। |

## सिम्युलेटर आज़माएं

Windows पर **`commands/windows/Simulator.cmd`** पर डबल-क्लिक करें। कोई कंट्रोलर, एडमिन अधिकार या डाउनलोड नहीं: यह Windows के साथ आने वाले .NET Framework से बिल्ड होता है।

1. डिस्क चुनें और एक RAID स्तर चुनें।
2. योजना की गणना करें: क्षमता और अनुमत विफलताएँ।
3. ऐरे बनाएं, फिर किसी डिस्क पर राइट-क्लिक कर उसे विफल करें या बदलें।

| RAID | डिस्क | अनुमत विफलताएँ | उपयोग योग्य डिस्क |
| --- | --- | --- | --- |
| 0 | 1 से | 0 | N |
| 1 | 2 | 1 | 1 |
| 5 | 3 से | 1 | N − 1 |
| 6 | 4 से | 2 | N − 2 |
| 10 | 4 से, सम | प्रति जोड़ी एक | N / 2 |
| 50 | 2+ × 3+ | प्रति समूह एक | N − समूह |
| 60 | 2+ × 4+ | प्रति समूह दो | N − 2 × समूह |

विस्तृत नियम (रूसी में): [सिमुलेशन गाइड](SIMULATION.md)।

## कमांड

जो कुछ भी चलाया जा सकता है वह [commands](../commands) फ़ोल्डर में सिस्टम अनुसार है।

| Windows: डबल-क्लिक | क्या करता है |
| --- | --- |
| `Simulator.cmd` | RAID सिम्युलेटर, किसी भी कंप्यूटर के लिए सुरक्षित |
| `Panel.cmd` | वास्तविक Adaptec कंट्रोलर पढ़ता है |
| `Raidctl.cmd` | सहेजी गई रिपोर्ट को JSON में बदलता है |
| `maxView-password.cmd` | `maxview` खाता बनाता है या नया पासवर्ड सेट करता है |
| `maxView-open.cmd` | maxView लॉगिन पृष्ठ खोलता है |
| `Build-and-check.cmd` | ऐप बिल्ड कर जाँचता है |

| सिस्टम | रिपोर्ट टूल | परीक्षण |
| --- | --- | --- |
| macOS | `sh commands/macos/raidctl.command` | `sh commands/macos/test.command` |
| Ubuntu और अन्य Linux | `sh commands/linux/raidctl.sh` | `sh commands/linux/test.sh` |

सिम्युलेटर और पैनल की विंडो केवल Windows पर चलती हैं।

## raidctl

![raidctl सहेजी गई कंट्रोलर रिपोर्ट पढ़ता है](demo.gif)

आपको [Rust](https://www.rust-lang.org/tools/install) चाहिए। कोई अन्य निर्भरता नहीं। बिना आर्गुमेंट के टूल नमूना रिपोर्ट दिखाता है; अपनी पढ़ने के लिए:

```sh
sh commands/linux/raidctl.sh inspect report.txt
```

Windows पर: `commands\windows\Raidctl.cmd inspect C:\reports\report.txt`।

| कमांड | क्या करता है |
| --- | --- |
| `inspect FILE` | सहेजी गई `GETCONFIG` रिपोर्ट को JSON के रूप में छापता है |
| `cache-import FILE` | सीरियल नंबर हटाकर रिपोर्ट सहेजता है |
| `cache-show` | नवीनतम स्नैपशॉट और उसकी आयु दिखाता है |
| `doctor` | सूचीबद्ध करता है कि यह बिल्ड क्या कर सकता है |

## वास्तविक कंट्रोलर के लिए पैनल

1. Microchip से आधिकारिक **ARCCONF 3.07.23980** लें और उसे `app/windows/vendor/arcconf` में रखें ([निर्देश](../app/windows/vendor/README.md))।
2. `commands/windows/Panel.cmd` पर डबल-क्लिक करें और एडमिन अधिकार दें।
3. **«Прочитать состояние»** (स्थिति पढ़ें) दबाएं।

पैनल केवल पढ़ता है, स्वयं कभी पोल नहीं करता, और 15 मिनट में अधिकतम एक बार रीडिंग दोहराता है। शुरू होने पर यह ARCCONF के हस्ताक्षर की जाँच करता है।

## maxView पासवर्ड रीसेट करें

**maxView Storage Manager** Adaptec कंट्रोलर के लिए वेंडर का अपना प्रोग्राम है। यह ब्राउज़र में `https://127.0.0.1:8443` पर खुलता है और लॉगिन माँगता है। वह लॉगिन कंट्रोलर, ऐरे या डिस्क का पासवर्ड नहीं, बल्कि **एक Windows खाता** है। इसलिए भूला हुआ पासवर्ड Windows में बदला जाता है और पुराना नहीं चाहिए।

`maxView-password.cmd` यह `maxview` नामक एक अलग खाते के लिए करता है:

1. `commands/windows/maxView-password.cmd` पर डबल-क्लिक करें और एडमिन अधिकार दें।
2. नया पासवर्ड दो बार टाइप करें और **Change password and save** दबाएं। यदि खाता अभी नहीं है, तो बटन **Create maxview admin** कहता है।
3. maxView पृष्ठ खुलता है। `maxview` और नए पासवर्ड से साइन इन करें।

```mermaid
flowchart LR
  A[maxView-password.cmd] --> B[Windows खाता maxview]
  A --> C[इस कंप्यूटर का .env]
  B --> D[maxView में साइन इन]
```

- **यह खाता पूरे कंप्यूटर का एडमिन है।** मज़बूत पासवर्ड चुनें। ज़रूरत न हो तो एडमिन के रूप में `net user maxview /delete` चलाएं।
- आपका अपना Windows खाता, ऐरे, डिस्क और ड्राइवर नहीं बदलते। यदि पहले से कोई अन्य `maxview` खाता है, तो टूल रुक जाता है।
- पासवर्ड प्रोजेक्ट फ़ोल्डर के `.env` में सादे टेक्स्ट में सहेजा जाता है। केवल आप, सिस्टम और एडमिन इसे खोल सकते हैं, और Git इसे अनदेखा करता है।
- फिर भूल गए? `.env` में `MAXVIEW_PASSWORD` देखें, या टूल फिर चलाएं।
- अब भी साइन इन नहीं हो रहा? जाँचें कि Windows सेवाओं में maxView वेब सर्वर और Redfish सर्वर चल रहे हैं। नया पासवर्ड उन्हें शुरू नहीं करता।

सिम्युलेटर, पैनल और raidctl को इस पासवर्ड की ज़रूरत नहीं।

## तकनीकी स्टैक

| भाग | तकनीकें |
| --- | --- |
| **Windows ऐप** | ![C#](https://img.shields.io/badge/C%23-512BD4?logo=dotnet&logoColor=white) ![.NET Framework](https://img.shields.io/badge/.NET%20Framework-512BD4?logo=dotnet&logoColor=white) ![WinForms](https://img.shields.io/badge/WinForms-0078D4) |
| **raidctl** | ![Rust](https://img.shields.io/badge/Rust-000000?logo=rust&logoColor=white) |
| **टूल** | ![PowerShell](https://img.shields.io/badge/PowerShell-5391FE) ![Make](https://img.shields.io/badge/Make-6D00CC?logo=gnu&logoColor=white) ![Adaptec ARCCONF](https://img.shields.io/badge/Adaptec%20ARCCONF-5A6472) |
| **गुणवत्ता** | ![cargo test](https://img.shields.io/badge/cargo%20test-000000?logo=rust&logoColor=white) |

## संरचना

```text
commands/          जो आप चलाते हैं: windows, macos, linux
app/
  windows/         पैनल और सिम्युलेटर (C#), PowerShell स्क्रिप्ट
    vendor/        ARCCONF के लिए जगह, शामिल नहीं
  raidctl/         रिपोर्ट टूल (Rust): Cargo.toml, src, tests
  assets/          आइकन और कवर
docs/              अनुवाद, चित्र, गाइड
```

## सीमाएँ

- एक कंट्रोलर (बिना डिस्क के ASR81605ZQ) के साथ जाँचा गया। वास्तविक डिस्क वाली रिपोर्ट का परीक्षण नहीं हुआ।
- वास्तविक ऐरे न बनाता न हटाता है, कैश नहीं बदलता, फ़र्मवेयर अपडेट नहीं करता।
- सिम्युलेटर क्षमता और विफलताओं का मॉडल बनाता है, गति या पुनर्निर्माण समय का नहीं।

**आगे:** Windows और Linux के लिए एक साझा ऐप, भौतिक डिस्क का नक्शा, अंग्रेज़ी विंडो।

## लेखक और लाइसेंस

Denis Gutsuliak ([d9911.org](https://d9911.org/)), 2026। कोड और आर्टवर्क: [MIT](../LICENSE)। ARCCONF, maxView, ड्राइवर और फ़र्मवेयर उनके वेंडर के हैं और शामिल नहीं हैं: [तृतीय-पक्ष सूचनाएँ](THIRD-PARTY-NOTICES.md)। यह प्रोजेक्ट Microchip या Adaptec से संबद्ध नहीं है।
