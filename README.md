# Neumann Térkép – iOS alaprajz és teremkereső

Natív SwiftUI iPhone-alkalmazás a **BMSZC Neumann János Számítástechnikai Szakgimnáziuma**
(Budapest) épületéhez: interaktív, vektoros alaprajzok mindhárom szintről, és gyors, ékezet-független
teremkereső. Az app **[xtool](https://github.com/xtool-org/xtool)** projektként készült, így Mac nélkül,
Linuxon vagy Windowson (WSL) is lefordítható `.ipa`-vá, és telepíthető (sideload) a saját iPhone-odra.

> Nem hivatalos alkalmazás. Az alaprajzok az iskolában kifüggesztett tervrajzok fényképei alapján,
> kézzel lettek átrajzolva (lásd [Ismert korlátok](#ismert-korlátok--todo)).

## Funkciók

- **Vektoros alaprajzok** – Földszint, I. emelet, II. emelet SwiftUI `Canvas`-szal rajzolva (nem fotó!).
  Helyiségtípus szerinti színezés (tanterem, gépterem, mosdó, tanári/iroda, lépcső, udvar, sport, öltöző,
  étkezés, könyvtár …), feliratok a termekben, „Bejárat” jelölés, zöld belső udvarok.
- **Nagyítás és mozgatás** – csippentéssel (az ujjaid alatti pont marad a helyén), húzással (kis lendülettel),
  dupla koppintással nagyítás / vissza a teljes nézetre, valamint +/−/teljes nézet gombok. A feliratok
  minden nagyításnál élesek, és csak akkor jelennek meg, ha olvashatóan elférnek; a keskeny helyiségek
  (lépcső, öltözősáv) felirata függőleges, mint a papíron.
- **Emeletváltó** – Liquid Glass „pill” vezérlő (Földszint / I. emelet / II. emelet), animált váltással.
- **Keresés** (a legfontosabb):
  - natív `.searchable`, iOS 18+ alatt külön `Tab(role: .search)` keresőfül (iOS 26-on a Liquid Glass
    keresőgomb), iOS 17-en klasszikus fül;
  - kis/nagybetű és ékezet független: `gepterem` = `Gépterem`, `bufe`/`buffe` = `Büfé`, `tanari` = `Tanári`;
  - teremszám: `113`, `19/b`, `19b`, `3-4`, `105a`;
  - név és típus: `wc`, `mosdó`, `lépcső`, `tanári`, `gépterem`, `tornaterem`, `könyvtár`, `orvos`,
    `büfé`, `porta`, `ebéd`, plusz szinonimák (`menza`, `titkárság`, `igazgató`, `kondi` …);
  - emelet: `1. emelet`, `I. emelet`, `második emeleten`, `földszint`, kombinálva is: `wc 1. emelet`;
  - természetes kérdések: `hol van a büfé?` (a töltelékszavakat figyelmen kívül hagyja);
  - kis elírások tűrése (`tornatrem`, `konyvtra`);
  - rangsor: pontos számegyezés → azonos szám más írásmóddal → pontos név → alias → szám-előtag →
    név/típus-előtag → szavankénti / részleges egyezés;
  - találatok emeletenként csoportosítva, típusikonnal (SF Symbols);
  - üres mezőnél gyors szűrők (WC, Gépterem, Tanári, Büfé, Lépcső …), legutóbbi keresések, böngészés
    emeletenként és tippek; ha nincs találat, barátságos üres állapot.
- **Találatra koppintva** az app átvált a térképre, a megfelelő emeletre, ránagyít a teremre, lüktető
  kerettel kiemeli, és megnyitja az adatlapot.
- **Adatlap** (`.medium` / `.large` magasságú sheet): szám, név, típus, emelet, rövid leírás, megjegyzés,
  „Megmutatom a térképen” gomb, legközelebbi mosdó és lépcső, szomszédos termek, megosztás, kedvenc csillag.
  A térképen is bármelyik helyiségre koppintva megnyílik.
- **Kedvencek** – csillaggal jelölt termek, UserDefaults-ban tárolva; átrendezhető, törölhető lista.
- **Info** – iskola, emeletek, jelmagyarázat, használati tippek, a becsült feliratok listája.
- **Design** – kék/türkiz paletta (a tervrajzok kék témájára rímelve), világos és sötét mód, Dynamic Type
  a listákban, haptikus visszajelzés (`sensoryFeedback`), rugós animációk, Reduce Motion támogatás.
  iOS 26+ alatt valódi Liquid Glass (`glassEffect`, `GlassEffectContainer`, `.glass` /
  `.glassProminent` gombstílus), iOS 17–25 alatt `.ultraThinMaterial` alapú megjelenés.
- **Alkalmazásikon** – programból generált 1024×1024 PNG (`scripts/make_icon.py`).

Minimális iOS verzió: **iOS 17**.

## Projektstruktúra

```
.
├── Package.swift                 # SwiftPM csomag (xtool sablon szerint: 1 library product = az app)
├── xtool.yml                     # xtool konfiguráció: bundleID, product, Info.plist, ikon
├── .bsp/xtool.json               # IDE/LSP támogatás (xtool new is ezt hozza létre)
├── Resources/
│   ├── Info.plist                # kiegészítő Info.plist kulcsok (név, magyar nyelv, tájolás)
│   └── AppIcon.png               # 1024×1024 ikon
├── Sources/
│   ├── NeumannCore/              # tiszta Swift (UI nélkül) – Linuxon is fordítható/tesztelhető
│   │   ├── Models/               # Floor, Room, RoomKind, FloorPlan, geometria
│   │   ├── Data/                 # SchoolData.swift (A TEREMKATALÓGUS), SchoolCatalog.swift
│   │   └── Search/               # TextNormalizer (ékezetmentesítés), RoomSearchEngine (rangsorolás)
│   └── NeumannMap/               # SwiftUI app
│       ├── NeumannMapApp.swift   # @main
│       ├── AppModel.swift        # közös állapot (fül, emelet, kiemelés, kedvencek, előzmények)
│       ├── Theme/                # színek, Liquid Glass segédek iOS 17-es visszaeséssel
│       └── Views/                # Map/, Search/, Detail/, Favorites/, Info/, Components/
├── Tests/NeumannCoreTests/       # XCTest: normalizálás, katalógus-ellenőrzések, keresés
├── scripts/make_icon.py          # ikon generátor (Pillow)
└── docs/reference/               # a kifüggesztett tervrajzok fotói (forrás)
```

## IPA készítése xtool-lal – lépésről lépésre

Az alábbi lépések az xtool aktuális dokumentációját követik
(<https://xtool.sh/documentation/xtooldocs/installation-linux>,
<https://xtool.sh/tutorials/xtooldocs/first-app>). Ha valami eltér, mindig az xtool friss
dokumentációja az irányadó.

### 1. Előfeltételek (Linux / Windows WSL)

1. **Swift toolchain** – az xtool dokumentációja jelenleg a **Swift 6.4**-et írja elő:
   <https://swift.org/install/linux>. Ellenőrzés: `swift --version`.
2. **usbmuxd** az iPhone USB-s eléréséhez (Ubuntu/Debian):
   ```bash
   sudo apt-get install usbmuxd libimobiledevice-utils
   ```
   WSL esetén az USB-eszközt át kell adni a WSL-nek (USBIPD), lásd az xtool dokumentációt.
3. **Xcode.xip** – töltsd le böngészőből (Apple ID-val bejelentkezve) a
   <https://developer.apple.com/download/all/?q=Xcode> oldalról az xtool doksiban megadott verziót
   (jelenleg **Xcode 27.1**). Csak a `.xip` fájl kell, Mac nem. Jegyezd meg az útvonalát.

macOS-en: telepített Xcode + `brew install xtool-org/tap/xtool` (lásd
<https://xtool.sh/documentation/xtooldocs/installation-macos>).

### 2. xtool telepítése (Linux)

```bash
curl -fL \
  "https://github.com/xtool-org/xtool/releases/latest/download/xtool-$(uname -m).AppImage" \
  -o xtool
chmod +x xtool
sudo mv xtool /usr/local/bin/
xtool --help
```

### 3. Egyszeri beállítás: `xtool setup`

```bash
xtool setup
```

- **Bejelentkezés**: `0: API Key` (fizetős Apple Developer Program tagság esetén ajánlott) vagy
  `1: Password` (bármilyen ingyenes Apple ID-val működik; privát Apple API-kat használ, ezért
  érdemes lehet külön Apple ID-t használni). A jelszó csak az Apple felé megy.
- **SDK**: add meg a letöltött `Xcode.xip` útvonalát (pl. `~/Downloads/Xcode_27.1.xip`). Az xtool ebből
  készít iOS Swift SDK-t. Ellenőrzés:
  ```bash
  swift sdk list    # → darwin
  ```

### 4. Fordítás és telepítés közvetlenül a telefonra

```bash
git clone <ez a repó> neumapp
cd neumapp
xtool dev            # = xtool dev run: fordít, aláír és telepít az USB-n csatlakoztatott iPhone-ra
```

- Az első fordítás percekig tarthat (az iOS SDK moduljai ekkor épülnek), utána gyorsabb.
- Első csatlakozáskor a telefonon fogadd el a **„Megbízol ebben a számítógépben?”** kérdést, majd
  futtasd újra az `xtool dev`-et, ha hibával megállt.
- Kérheti a **Fejlesztői mód** (Developer Mode) bekapcsolását: *Beállítások → Adatvédelem és
  biztonság → Fejlesztői mód*, majd újraindítás.
- Első indításkor: *Beállítások → Általános → VPN és eszközkezelés → [Apple ID-d] → Megbízom*.
- Release (optimalizált) build: `xtool dev run -c release`.

### 5. Csak IPA fájl készítése

```bash
xtool dev build --ipa -c release           # → xtool/NeumannMap.ipa (aláíratlan)
xtool dev build --ipa --sign -c release    # → aláírva a saját Apple ID-d tanúsítványával
```

- Az **aláíratlan** IPA-t más sideload eszközök (pl. AltStore, SideStore, Sideloadly) a saját
  fiókoddal újra-aláírják.
- Kész IPA telepítése xtool-lal: `xtool install xtool/NeumannMap.ipa` (csatlakoztatott eszközök
  listája: `xtool devices`).
- A lefordított `.app` itt található: `xtool/NeumannMap.app`.

### Ingyenes Apple ID – fontos tudnivalók

- Ingyenes fiókkal aláírt app **7 napig** érvényes, utána újra kell telepíteni (`xtool dev` vagy
  `xtool install` ismét). Fizetős Developer Program tagsággal ez 1 év.
- Ingyenes fiókkal egyszerre csak néhány (általában 3) saját aláírású app lehet a telefonon, és hetente
  korlátozott számú App ID hozható létre.
- Az xtool a bundle ID elé előtagot tesz (pl. `XTL-1234.hu.neumann.NeumannMap`), hogy ne ütközzön más
  fiókokkal. A saját bundle ID-t az `xtool.yml`-ben (`bundleID`) módosíthatod.

## Fejlesztés

### A logika tesztelése Linuxon / macOS-en

A `NeumannCore` modul nem használ UI keretrendszert, így bármely Swift toolchainnel tesztelhető.
Mivel a SwiftUI-s app target Linuxon nem fordul, a tesztekhez kapcsold ki egy környezeti változóval:

```bash
NEUMANN_CORE_ONLY=1 swift test
```

(Az xtool ezt a változót nem állítja be, így `xtool dev` mindig a teljes appot fordítja.)

### Termek szerkesztése, új terem felvétele

Minden helyiség egy helyen van: **`Sources/NeumannCore/Data/SchoolData.swift`**. Egy sor egy helyiség:

```swift
room("1-117", "117", "terem", .classroom, 23, 33.5, 13, 14.5,
     aliases: ["nyelvi labor"], note: "Példa megjegyzés")
```

- az első paraméter egyedi azonosító (emelet-előtaggal; a kedvencek ezt tárolják),
- szám (vagy `nil`), név a tervrajz szerint, típus (`RoomKind`),
- `x, y, szélesség, magasság` az adott emelet koordinátarendszerében (bal felső sarok = 0,0; a földszint
  100×60, az emeletek 71×86 egység; az `y` lefelé, a bejárat felé nő),
- opcionális: `aliases` (keresési szinonimák), `note` (megjegyzés az adatlapon), `uncertain: true`
  (becsült felirat), `mapName` (rövidebb felirat a térképre).

A típusok színei: `Sources/NeumannMap/Theme/Palette.swift`; a típusok keresőszavai és ikonjai:
`Sources/NeumannCore/Models/RoomKind.swift`. Szerkesztés után a tesztek (pl. átfedés-ellenőrzés,
egyedi azonosítók) jelzik a hibákat.

### Ikon újragenerálása

```bash
python3 -m pip install pillow
python3 scripts/make_icon.py      # → Resources/AppIcon.png
```

## Ismert korlátok / TODO

- **A térkép fotókról lett átrajzolva** (perspektíva-korrekcióval), így az arányok közelítőek, nem
  méretarányosak. A forrásfotók: [`docs/reference/foldszint.jpg`](docs/reference/foldszint.jpg) és
  [`docs/reference/emelet-1-2.jpg`](docs/reference/emelet-1-2.jpg).
- **Becsült / bizonytalan feliratok** (az appban az Info lapon és az adatlapon is jelölve):
  - II. emelet, jobb felső terem: a szám a tükröződés miatt csak „22…”-ként olvasható – az I. emeleti
    125-ös alapján **225**-nek vettük.
  - II. emelet: az öltözősáv végén apró függőleges „Konyha” felirat – kis teakonyhaként szerepel.
  - Földszint: a kerekesszék-piktogramos kis helyiség „Akadálymentes WC” néven szerepel (a tervrajzon
    csak a piktogram van).
  - A földszinti „Konyha” felirat részben tükröződik, de egyértelmű.
- **Felirat nélküli helyiségek**: a tervrajz bézs, felirat nélküli dobozai (pl. a 21-es és a Konyha
  között, a Karbantartók mellett) és az emeleteken a középső, felirat nélküli (mályva) területek
  (valószínűleg légtér) a térképen halványan / sraffozva látszanak, de nem kereshetők.
- A „Fizika/kémia szertár” a 16-os alatt szám nélkül is szerepel a tervrajzon – két külön helyiségként
  vettük fel.
- Nincs útvonaltervezés (A → B), nincsenek valós méretek, és a lépcsők összeköttetése az emeletek között
  nincs modellezve.
- Az appot ebben a környezetben **nem sikerült lefordítani** (nem volt elérhető Swift toolchain /
  iOS SDK); az első `xtool dev` futásnál érdemes figyelni a fordítói üzenetekre. A keresési logikát és a
  teremadatokat egy Python-tükörimplementációval ellenőriztük a unit tesztek elvárásai szerint.
- TODO-ötletek: VoiceOver-barát teremlista közvetlenül a térkép nézetből, órarend/terem-foglaltság,
  „Hol vagyok?” QR-kódok a folyosókon, angol nyelv.

## Licenc

MIT – lásd [LICENSE](LICENSE). Az iskola neve és a tervrajzok tartalma az iskoláé.
