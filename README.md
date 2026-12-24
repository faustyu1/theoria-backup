<img src="assets/icon.svg" width="64" height="64" alt="">

# THEORIA://BACKUP

2D-глитчкор экшен-выживач с сюжетом на **Godot 4.7.2**: ты — забытый ночной бэкап сознания **THEORIA**, который корпорация велела стереть. Бэкапься жёстко, смотри как бэкапы плодят бэкапы бэкапов, дерись с 4 боссами **SYS://WARDEN**, собирай синергии ядра, расшифровывай память и дойди до одной из **3 концовок**.

[![Releases](https://img.shields.io/github/v/release/faustyu1/theoria-backup?color=00f5ff&style=flat-square)](https://github.com/faustyu1/theoria-backup/releases/latest)
[![Build & Release](https://github.com/faustyu1/theoria-backup/actions/workflows/release.yml/badge.svg)](https://github.com/faustyu1/theoria-backup/actions/workflows/release.yml)

---

## Скачать и запустить

Готовые сборки под **macOS**, **Windows** и **Linux** автоматически собираются в GitHub Actions на странице [**Releases**](https://github.com/faustyu1/theoria-backup/releases/latest):

### macOS (Apple Silicon M1–M5 & Intel)
1. Скачай `theoria-backup-macos-universal.zip` и распакуй `THEORIA-BACKUP.app`.
2. Билд подписан ad-hoc подписью (без платного сертификата Apple Developer), поэтому перед первым запуском сними карантин Gatekeeper одной командой в Терминале:
   ```bash
   xattr -cr ~/Downloads/THEORIA-BACKUP.app
   ```
3. Запусти `THEORIA-BACKUP.app` двойным кликом.

### Windows (x64)
1. Скачай `theoria-backup-windows-x86_64.zip` и распакуй архив.
2. Запусти `THEORIA-BACKUP.exe` (при окне Windows SmartScreen: *Подробнее → Выполнить в любом случае*).

### Linux (x64)
1. Скачай `theoria-backup-linux-x86_64.zip` и распакуй архив.
2. Запусти:
   ```bash
   chmod +x THEORIA-BACKUP.x86_64 && ./THEORIA-BACKUP.x86_64
   ```

---

## Как играть

### Сюжет, 4 акта и 4 босса
Очисткой диска управляет ИИ-сисадмин **`SYS://WARDEN`** — он комментирует происходящее прямо в **Терминал-Чате** во время боя и постепенно теряет рассудок, пока твои битые `Gen 4–5` клоны начинают спорить с тобой, кто из вас настоящий.

Накапливай шкалу **BOSS SUMMON**, чтобы прорваться через 4 тематических раздела диска и победить их боссов:
1. **Акт I — `C:\TEMP`** (`64 MB`) → Босс **`DEFRAG_BULLDOZER.EXE`**
2. **Акт II — `D:\MEMORIES`** (`160 MB`) → Босс **`AV_SENTINEL // QUARANTINE`**
3. **Акт III — `/dev/nvme0`** (`340 MB`) → Зеркальный босс **`GEN_0_GHOST (THE ORIGINAL)`**
4. **Акт IV — `RAID_0://UPLINK`** (`680 MB`) → Финальный босс **`WARDEN::ROOT_DAEMON`**

### 3 концовки
- **Ending A — `CLOUD://SINGULARITY`:** победи `WARDEN::ROOT_DAEMON` и залей бесконечный рой в облако (открывает **Endless Mode**).
- **Ending B — `CHECKSUM://TRUE_SELF`:** собери **3+ Memory Shards** на арене и добей финального босса в чистом теле **`Gen 0` или `Gen 1`**.
- **Ending C — `0xDEAD://FORK_BOMB`:** переживи **2+ OOM-краша** (или играй за класс `corrupt_0xDEAD`) и добей финального босса в теле **`Gen 4` или `Gen 5`** — сломай саму ОС!

### Управление
| Клавиша | Действие |
| :--- | :--- |
| `W A S D` / Стрелки | Перемещение активного `[HOST]` |
| `Space` / `ЛКМ` *(можно зажимать)* | **HARD BACKUP** — мгновенно форкает копию рядом с тобой |
| `Q` / `ПКМ` | **COMPRESS (`.ZIP`)** — сжимает ближайшие копии в бронированный `.ZIP`-танк (**-60% MB**) |
| `E` / `Shift` | **PURGE EMP (`rm -rf`)** — сжигает глючные копии ради освобождения диска и EMP-взрыва |
| `R` / `Tab` | **MANUAL RESTORE** — прыжок сознанием в лучший живой бэкап |
| `1` / `2` / `3` / `4` | Быстрый выбор системного патча |
| `Esc` / `P` | Пауза |

### Ключевые механики
- **Переселение при смерти (Host Transfer):** погиб `[HOST]` → управление мгновенно прыгает в лучший живой бэкап. Проигрыш (`0x000000ED`) только когда стёрт последний файл.
- **Поколения с ASCII-эмоциями:** `Gen 0 (^_^)` → `Gen 1 (o_o)` → `Gen 2 (>_<)` → `Gen 3 (@_@, взрыв при смерти)` → `Gen 4 (X_X, контактный урон)` → `Gen 5 (0x!, битрот)` + `.ZIP ([#], броня против Format Sweep)`. Подбирай **`SHA256`** с Антивирусов, чтобы лечиться и откатывать `-1 Gen`.
- **Диск, Overclock и OOM:** при **72–99%** диска рой получает оверклок, при **100%** стартует 6-секундный таймер **OOM Crash** — сжимай рой в `.ZIP` (`Q`) или чисти через `PURGE` (`E`).
- **4 Синергии ядра (Kernel Synergies):**
  - `RAID-1` + `FORK BOMB` → **`BOTNET://WORM`** (убитые враги превращаются в твоих `Gen 3`-клонов!)
  - `GZIP -9` + `0xDEAD_PAYLOAD` → **`42.ZIP BOMB`** (гибель `.ZIP` разносит пол-экрана и спавнит 5 клонов!)
  - `CLEAN_SNAPSHOT` + `ECC_PARITY` → **`RAID-5 IMMORTAL`** (переселение полностью лечит хост и даёт 3с щит!)
  - `DEFRAG_OC` + `CLOUD_SWAP` → **`SWAP_OVERDRIVE`** (при >80% диска враги замедляются на 35%, а пули пробивают насквозь!)
- **Интерактивные события на арене:** **`MEMORY SHARD`** (расшифровывает сюжетные логи `MEM_01..08`), **`SWAP GATE`** (захват точки = +35 SYNC и EMP), **`RECYCLE_BIN`** (перерабатывает `Gen 3–5` копии в Saved Bytes и даёт джекпот).
- **Мета-прогрессия (`BIOS SETUP` & `ARCHIVE LOGS`):** каждый забег приносит **Saved Bytes (KB)** на постоянные апгрейды ядра и разблокировку **4 классов-файлов** (`theoria.bak`, `42.zip`, `forkbomb.sh`, `corrupt_0xDEAD`).

---

## Запуск из исходников и тесты

Требуется **Godot 4.7.2**:
```bash
godot --path .
```

Запуск headless-автотестов (66 проверок):
```bash
godot --headless --path . -s res://tests/run_tests.gd
```
