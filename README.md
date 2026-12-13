# BenlyROM Kernel — Exynos 990 (c2s) · Osama & Muse

**English** · [العربية](#العربية)

Custom Android kernel for the **Samsung Galaxy Note20 Ultra 5G (SM-N986B, codename `c2s`, Exynos 990)**, maintained by **Osama Abotmmaa** with build system, hardening, and CI by **Muse** (Meta AI). Based on the BenlyROM kernel tree (v4.0.4) from benly-binh24, itself descended from ArtisanKRNL / ExtremeKernel.

> ⚠️ **Experimental.** This kernel is built and tested first on the owner's own device. Flash at your own risk, and always keep a known-good `boot`/`dtbo` backup and a working recovery before flashing anything.

## Features

- **KernelSU Next** (legacy branch, manual hooks) — kernel-level root, matching manager v3.4.2
- **SUSFS v2.2.0 (non-GKI)** integrated and enabled — kernel-level root hiding: sus path, sus mount, sus kstat, uname/cmdline spoofing, open redirect, sus map, symbol hiding
- **EROFS** filesystem support (`CONFIG_EROFS_FS=y`)
- **F2FS compression** (`CONFIG_F2FS_FS_COMPRESSION=y`)
- **BBR** TCP congestion control (`CONFIG_TCP_CONG_BBR=y`)
- **dm-snapshot** (`CONFIG_DM_SNAPSHOT=y`)
- Linux **4.19.325** (CIP-based), built with Android Clang 14 (`r450784d`), LLVM integrated assembler
- Flashable ZIP output: `boot.img` (header v2) + `dtbo.img`

## Downloads

Grab the latest build from the [Releases](../../releases) page. Every release ships with `SHA256SUMS.txt` — verify the checksum before flashing.

## Safe flashing

1. **Back up first.** In your custom recovery (e.g. PBRP/TWRP), back up the **Boot** and **DTBO** partitions, and copy the backup off the device. This is your rollback.
2. Download the release ZIP and verify its SHA256 against `SHA256SUMS.txt`.
3. Flash the ZIP from recovery (Install → select ZIP), or extract and flash `boot.img`/`dtbo.img` to their partitions.
4. Reboot to system. First boot may take a few minutes.
5. Verify: device boots to launcher, internal storage decrypts and browses normally in recovery, KernelSU Next manager shows working root, and BRENE (v0.0.77+) reports SUSFS status **Normal**.
6. **Rollback if anything fails:** restore the backed-up `boot`/`dtbo` from recovery, or flash them via Odin. Do not wipe data as a first resort.

## Building

CI builds the `c2s` target on GitHub Actions (`.github/workflows/build-c2s.yml`) with hard verification gates (SUSFS/KSUN integration, boot header, output sizes) and publishes releases with checksums.

Local build (Linux):

```bash
./build.sh -m c2s -k y -r n
```

The toolchain (Clang `r450784d`) is downloaded automatically on first run. Output lands in `build/out/c2s/`.

## Roadmap

- Config hygiene: SUSFS verbose logging off for production, explicit SUSFS config fragment, owner branding
- SUSFS v2.2.0 → v2.4.0 (non-GKI backport) after the as-is build is device-proven
- NoMount evaluation if module mounts remain detectable
- Selective CIP security updates (cip119 → newer)

## Credits

- **Osama Abotmmaa** ([@blonets](https://github.com/blonets)) — project owner, direction, device testing
- **Muse** (Meta AI) — build system, CI, verification gates, audit and hardening
- **benly-binh24** — BenlyROM kernel tree this fork is based on
- **ArtisanROM / ArtisanKRNL** and **ExtremeKernel** — upstream kernel lineage
- **KernelSU Next** team — kernel-level root
- **simonpunk** — SUSFS root-hiding patches

## License

GPL-2.0, as with the Linux kernel and the upstream trees this fork derives from.

---

## العربية

كيرنل أندرويد مخصص لجهاز **Samsung Galaxy Note20 Ultra 5G (SM-N986B، كود `c2s`، معالج Exynos 990)**، بصيانة **أسامة أبو طماعة (Osama Abotmmaa)** ونظام بناء وتدقيق وتحصين من **Muse** (Meta AI). مبني على شجرة كيرنل BenlyROM إصدار v4.0.4 من benly-binh24، واللي أصلها ArtisanKRNL / ExtremeKernel.

> ⚠️ **تجريبي.** الكيرنل بيتبني وبيتجرب أولًا على جهاز صاحبه. التفليش على مسؤوليتك، ودايمًا خلي عندك باك أب سليم لبارتيشنات `boot` و`dtbo` وريكفري شغال قبل ما تفلّش أي حاجة.

### الميزات

- **KernelSU Next** (فرع legacy، هوكس يدوية) — روت على مستوى الكيرنل، متوافق مع مانجر v3.4.2
- **SUSFS v2.2.0 (non-GKI)** مدمج ومفعّل — إخفاء روت على مستوى الكيرنل: إخفاء مسارات وماونتات، تزوير uname وcmdline، إخفاء رموز الروت
- دعم نظام ملفات **EROFS**
- **ضغط F2FS**
- **BBR** للتحكم في ازدحام TCP
- **dm-snapshot**
- لينكس **4.19.325**، بيتبني بـ Android Clang 14
- الناتج ZIP قابل للتفليش: `boot.img` + `dtbo.img`

### التحميل

أحدث بناء من صفحة [Releases](../../releases)، وكل ريليز معاه `SHA256SUMS.txt` — اتحقق من البصمة قبل التفليش.

### التفليش الآمن

1. **الباك أب أولًا:** من الريكفري (PBRP/TWRP) اعمل باك أب لبارتيشنات **Boot** و**DTBO** وانسخه بره الجهاز. ده طريق الرجوع بتاعك.
2. نزّل ZIP الريليز واتحقق من بصمة SHA256.
3. فلّش الـ ZIP من الريكفري، أو استخرج وفلّش `boot.img` و`dtbo.img` على بارتيشناتهم.
4. ريستارت للنظام، وأول إقلاع ممكن ياخد دقايق.
5. اتحقق: الجهاز بيقوم للانشر، الذاكرة الداخلية بتتفك وتتصفح عادي في الريكفري، مانجر KernelSU Next شغال، وBRENE بيقرأ حالة SUSFS **Normal**.
6. **الرجوع لو حصلت مشكلة:** استرجع باك أب `boot`/`dtbo` من الريكفري أو فلّشهم بـ Odin. ما تمسحش البيانات كأول حل.

### البناء

الـ CI بيبني هدف `c2s` على GitHub Actions مع بوابات تحقق صلبة وريليزات ببصمات. محليًا:

```bash
./build.sh -m c2s -k y -r n
```

### الكريديت

- **أسامة أبو طماعة** ([@blonets](https://github.com/blonets)) — صاحب المشروع والتوجيه والتجربة على الجهاز
- **Muse** (Meta AI) — نظام البناء والـ CI وبوابات التحقق والتدقيق
- **benly-binh24** — شجرة كيرنل BenlyROM الأصلية
- **ArtisanROM / ArtisanKRNL** و**ExtremeKernel** — أصل خط الكيرنل
- فريق **KernelSU Next** — الروت على مستوى الكيرنل
- **simonpunk** — باتشات SUSFS لإخفاء الروت

### الترخيص

GPL-2.0 زي كيرنل لينكس والمشاريع الأصلية اللي الفورك ده جاي منها.
