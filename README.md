# BT Battery 🖱️🔋

macOS menu bar app that shows battery levels of connected Bluetooth devices (Magic Mouse, keyboard, AirPods…). No Xcode project needed — builds with a single `swiftc` command.

Jednoduchá macOS appka do menu baru, ktorá zobrazuje percentá batérie pripojených Bluetooth zariadení.

## Funkcie

- 🖱️ Percentá batérie priamo v menu bare (myš, klávesnica, slúchadlá)
- 🎧 AirPods zvlášť — ľavý, pravý aj nabíjacie puzdro
- 🔄 Automatická obnova každých 60 sekúnd + pri otvorení menu
- 🫥 Beží na pozadí bez ikony v Docku (`LSUIElement`)
- 🚫 Žiadne závislosti, žiadne povolenia — číta IORegistry a `system_profiler`

## Inštalácia

Stačia Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/chaotic-jk/bt-battery.git
cd bt-battery
./build.sh
open "BT Battery.app"
```

Ak chceš appku spúšťať automaticky po štarte Macu:
**Nastavenia systému → Všeobecné → Prihlasovacie položky** → pridaj `BT Battery.app`.

## Ako to funguje

- **Percentá batérie** číta z IORegistry — trieda `AppleDeviceManagementHIDEventService`, kľúče `BatteryPercent`, `BatteryPercentLeft/Right/Case`
- **Názvy zariadení** získava cez `system_profiler SPBluetoothDataType -json` na pozadí (IOBluetooth framework bez TCC povolenia vracia len MAC adresy, preto sa nepoužíva)
- Celá appka je jeden súbor `main.swift` (AppKit, `NSStatusItem`), kompiluje sa cez `swiftc` a balí do `.app` v `build.sh`

## Ukončenie

Klik na ikonku v menu bare → **Ukončiť** (⌘Q).
