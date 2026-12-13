# Full-tools kernel config — c2s (Osama Abotmmaa & Muse)

[English](#english) · [العربية](#العربية)

---

## English

### What this is

Osama ordered **all packages/tools added in full** to the kernel. This is
the complete config upgrade for `blonets/BenlyROMkernel_exynos990`
(c2s, v4.0.4, branch `bpf111`), prepared locally — **not pushed**.
Two fragments, applied in merge order (last wins):

```
make exynos9830_defconfig c2s.config ksu.config \
     config/full-tools-safe.config        # daily-driver variant
     # + config/full-tools-max.config     # TRIAL variant only
make olddefconfig
```

`build.sh` currently merges only `defconfig + <model>.config + ksu.config`;
the workflow must append the fragment(s) **after** `ksu.config`, or the
SUSFS log-off / TRY_UMOUNT settings can be silently overridden.

**NetHunter is deferred per Osama's order** — no NetHunter patches or
Wi-Fi adapter drivers are included. MAC80211 in the max fragment is the
generic stack only, explicitly flagged, ready for when the deferral lifts.

### Audit of the current defconfig (exact findings)

Audited `inspect/exynos9830_defconfig` (6,765 lines) symbol by symbol.
**Already present and correct** (now pinned in the safe fragment so they
cannot silently regress): KSUN + manual hook, SUSFS v2.2.0 with all
sub-features, EROFS+ZIP, F2FS compression (LZO/LZ4/ZSTD) + encryption,
ext4+encryption, overlayfs, FUSE, NTFS read, sdfat (exFAT), VFAT,
fs-verity, dm-verity/crypt/default-key/**dm-snapshot**, WireGuard,
BBR as default congestion control, iptables+conntrack+TPROXY, TUN, VETH,
BPF stack, cgroups, binder+binderfs, PSI, namespaces, seccomp, zram,
ARM64 crypto, USB configfs + FunctionFS + RNDIS + NCM + ACM, USB host
ethernet/storage/serial, UHID/uinput (host side).

**Gaps / defects found:**

| # | Finding | Fix |
|---|---------|-----|
| 1 | `CONFIG_KSU_SUSFS_ENABLE_LOG=y` — verbose SUSFS logging ON in a release defconfig (noise + detection surface) | safe: OFF |
| 2 | `CONFIG_KSU_SUSFS_TRY_UMOUNT=n` — odd literal `=n` form (canonical is `# … is not set`); feature itself off | safe: canonical OFF; max: trials ON |
| 3 | `CONFIG_KSU_ALLOWLIST_WORKAROUND` OFF, while Osama's proven ArtisanKRNL v4.0.1 runs it ON (KSUN bugreport) | safe: ON, flagged first-to-flip |
| 4 | BBR default but `NET_SCH_FQ`/`FQ_CODEL` OFF — BBR without fq pacing | safe: fq + fq_codel + CAKE |
| 5 | SquashFS OFF, all decompressors absent | max: SquashFS + XZ/ZSTD/LZ4/LZO + xattr |
| 6 | USB configfs MASS_STORAGE OFF, F_HID OFF, F_MTP OFF; UVC/UAC2 absent from tree | max: all, flagged trial |
| 7 | NTFS write OFF (old in-kernel driver) | max only; ntfs-3g preferred |
| 8 | NF_TABLES OFF (iptables-only firewall) | max: nftables + inet + compat |
| 9 | MAC80211 OFF — no USB Wi-Fi adapter path (NetHunter-adjacent) | max: stack only, drivers deferred |
| 10 | ISO9660/UDF, ECM/EEM/SERIAL gadget, BRIDGE, VLAN, CGROUP_NET_PRIO/CLASSID, FANOTIFY all OFF | safe: enabled (pure additions) |
| 11 | `CONFIG_EXFAT_FS` absent from tree — **not** a gap: sdfat covers exFAT; adding the symbol would be a silent no-op | documented, not added |
| 12 | KPROBES OFF — correct for manual-hook KSUN; keep off | pinned off in safe; max documents why |

### The two variants

**`config/full-tools-safe.config`** (153 symbols: 138 pinned as-is,
15 changes vs defconfig — the 15 are rows 1, 3, 4, 10 above).
Every line is justified inline. Nothing here changes boot path, hook
method, firewall backend, or USB descriptor surface. This is the
daily-driver candidate after the as-is 4.0.4 trial passes.

**`config/full-tools-max.config`** (31 symbols, all changes, applied on
top of safe). Trial-only: SUSFS try_umount, SquashFS, USB mass-storage
gadget, USB HID gadget, MTP/UVC/UAC2 gadget functions, NTFS write,
nftables, MAC80211, MACVLAN/IPVLAN/VXLAN/GENEVE, IPIP/GRE. Each block
documents its risk inline. Build/flash separately; if anything breaks,
bisect by block — one variable at a time. HID gadget in particular is
inert until userspace instantiates it, but its presence is a fingerprint;
keep it out of the daily build unless actively needed.

### Validation done locally

- Syntax: both fragments parse cleanly (no malformed lines, no duplicate
  symbols, all values `y`/`n`/quoted-string).
- Conflict check vs defconfig: safe = 15 intended changes, max = 31;
  safe∩max overlap is exactly the two intended overrides
  (TRY_UMOUNT, NTFS_RW) resolved by merge order.
- Not yet done (needs the tree): `olddefconfig` survival check — symbols
  absent from this 4.19 tree (SquashFS decompressors, UVC/UAC2, NFT_*
  children, MAC80211_LEDS) will only appear once their parents are on;
  any that still vanish are tree gaps to record, not force.

### Build/verify gates to add to the workflow

1. **Fragment merge step**: append fragment(s) after `ksu.config`;
   fail the build if the fragment file is missing.
2. **olddefconfig survival gate**: after merging, assert every symbol in
   the fragment(s) is present with the intended value in `out/.config`;
   print and fail on any dropped/changed symbol (dependency gap).
3. **Hiding gate**: assert `KSU=y`, `KSU_MANUAL_HOOK=y`, `KSU_SUSFS=y`,
   all SUSFS sub-features `=y`, `KSU_SUSFS_ENABLE_LOG` not set,
   `KPROBES` not set (safe variant).
4. **Variant labelling**: zip/release name must carry `SAFE` or `MAX`
   so a trial build can never be mistaken for the daily driver.
5. **Config artifact**: upload final `out/.config` with the release for
   auditability (and SHA256SUMS as already planned).
6. **Device acceptance** (unchanged criteria, per variant): boot to
   launcher, /data decryption + internal-storage browse/copy in
   recovery, KSUN manager working, BRENE SUSFS status Normal, SELinux
   Enforcing, Wi-Fi/camera/SPen/network smoke test. Max variant adds:
   MTP still works, hotspot/VPN/AFWall rules intact, internal Wi-Fi +
   Wi-Fi Calling intact, mass-storage tested only with a throwaway
   image, SquashFS mount test with a sample image.

### Rollback

Unchanged: backed-up boot/dtbo flashed back via recovery/Odin. Config
fragments are build-time only; no on-device state to clean.

---

## العربية

### ده إيه

أسامة طلب **إضافة كل الباكدجات والأدوات بالكامل** للكيرنل. دي ترقية
الكونفيج الكاملة لريبو `blonets/BenlyROMkernel_exynos990` (جهاز c2s،
إصدار v4.0.4، فرع `bpf111`)، مجهزة محليًا — **لسه ما اتدفعتش**.
فراجمنتين بيتركبوا بترتيب الدمج (الأخير بيكسب):

```
make exynos9830_defconfig c2s.config ksu.config \
     config/full-tools-safe.config        # نسخة الاستخدام اليومي
     # + config/full-tools-max.config     # نسخة تجريبية فقط
make olddefconfig
```

ملف `build.sh` حاليًا بيدمج `defconfig + <model>.config + ksu.config`
بس؛ لازم الـ workflow يضيف الفراجمنت **بعد** `ksu.config` وإلا إطفاء
لوج SUSFS وإعداد TRY_UMOUNT ممكن يتكتب فوقهم بصمت.

**NetHunter مؤجل بأمر أسامة** — مفيش باتشات NetHunter ولا درايفرات
أدابتر واي فاي. وجود MAC80211 في فراجمنت max هو الستاك العام بس،
ومعلّم صراحة، جاهز لما التأجيل يترفع.

### تدقيق الديفكونفيج الحالي (النتائج بالظبط)

اتدقق `inspect/exynos9830_defconfig` (6,765 سطر) رمز رمز.
**موجود وصح أصلًا** (واتثبت دلوقتي في فراجمنت safe عشان ما يقعش
بصمت): KSUN + manual hook، SUSFS v2.2.0 بكل خصائصه، EROFS+ZIP،
ضغط F2FS (LZO/LZ4/ZSTD) + تشفير، ext4+تشفير، overlayfs، FUSE،
NTFS قراءة، sdfat (exFAT)، VFAT، fs-verity،
dm-verity/crypt/default-key/**dm-snapshot**، WireGuard،
BBR كافتراضي، iptables+conntrack+TPROXY، TUN، VETH، ستاك BPF،
cgroups، binder+binderfs، PSI، namespaces، seccomp، zram،
تشفير ARM64، USB configfs + FunctionFS + RNDIS + NCM + ACM،
USB host للإيثرنت والتخزين والسيريال، UHID/uinput (جهة الهوست).

**الفجوات والعيوب اللي اتلقت:**

| # | النتيجة | الإصلاح |
|---|---------|---------|
| 1 | `CONFIG_KSU_SUSFS_ENABLE_LOG=y` — لوج SUSFS المفصّل شغال في ديفكونفيج إصدار (ضوضاء وسطح كشف) | safe: إطفاء |
| 2 | `CONFIG_KSU_SUSFS_TRY_UMOUNT=n` — صيغة `=n` الغريبة (القياسي `# … is not set`)؛ والخاصية نفسها مطفية | safe: إطفاء قياسي؛ max: تجربة تشغيل |
| 3 | `CONFIG_KSU_ALLOWLIST_WORKAROUND` مطفي، بينما ArtisanKRNL v4.0.1 المثبت عند أسامة مشغّله (من باج ريبورت KSUN) | safe: تشغيل، ومعلّم كأول حاجة ترجع لو حصلت مشكلة |
| 4 | BBR افتراضي بس `NET_SCH_FQ`/`FQ_CODEL` مطفيين — BBR من غير fq pacing | safe: fq + fq_codel + CAKE |
| 5 | SquashFS مطفي وكل مفككاته غايبة | max: SquashFS + XZ/ZSTD/LZ4/LZO + xattr |
| 6 | USB configfs MASS_STORAGE وF_HID وF_MTP مطفيين؛ UVC/UAC2 غايبين من الشجرة | max: الكل، معلّم تجريبي |
| 7 | كتابة NTFS مطفية (الدرايفر القديم) | max بس؛ ntfs-3g أفضل |
| 8 | NF_TABLES مطفي (فايروول iptables بس) | max: nftables + inet + compat |
| 9 | MAC80211 مطفي — مفيش طريق لأدابتر واي فاي USB (قريب من NetHunter) | max: الستاك بس، الدرايفرات مؤجلة |
| 10 | ISO9660/UDF وECM/EEM/SERIAL gadget وBRIDGE وVLAN وCGROUP_NET_PRIO/CLASSID وFANOTIFY كلهم مطفيين | safe: تفعيل (إضافات صافية) |
| 11 | `CONFIG_EXFAT_FS` غايب من الشجرة — **مش** فجوة: sdfat بيغطي exFAT؛ إضافة الرمز هتبقى no-op صامت | موثق، ما اتضافش |
| 12 | KPROBES مطفي — صح مع manual-hook KSUN؛ يفضل مطفي | مثبت مطفي في safe؛ max موثق السبب |

### النسختين

**`config/full-tools-safe.config`** (153 رمز: 138 مثبتين زي ما هم،
و15 تغيير عن الديفكونفيج — هم صفوف 1 و3 و4 و10 فوق). كل سطر مبرر
في مكانه. مفيش حاجة هنا بتغير مسار الإقلاع أو طريقة الهوك أو باك إند
الفايروول أو سطح واصفات USB. دي مرشحة الاستخدام اليومي بعد نجاح
تجربة 4.0.4 كما هي.

**`config/full-tools-max.config`** (31 رمز، كلهم تغييرات، بيتركب فوق
safe). تجريبي بس: SUSFS try_umount، SquashFS، USB mass-storage
gadget، USB HID gadget، وظائف MTP/UVC/UAC2، كتابة NTFS، nftables،
MAC80211، MACVLAN/IPVLAN/VXLAN/GENEVE، IPIP/GRE. كل بلوك موثق
مخاطرته في مكانه. يتبني ويتفلش لوحده؛ ولو حاجة وقعت نعزل بالبلوك —
متغير واحد في المرة. HID gadget بالذات خامل لحد ما اليوزرسبيس
ينشئه، بس وجوده بصمة؛ يفضل بره نسخة الاستخدام اليومي إلا لو محتاجه
فعلًا.

### التحقق اللي اتعمل محليًا

- الصياغة: الفراجمنتين بيتحللوا نضاف (مفيش سطور مشوهة ولا رموز
  مكررة، وكل القيم `y`/`n`/نص مقتبس).
- فحص التعارض مع الديفكونفيج: safe = 15 تغيير مقصود، max = 31؛
  وتقاطع safe∩max هو التجاوزين المقصودين بالظبط (TRY_UMOUNT و
  NTFS_RW) وبيتحسموا بترتيب الدمج.
- لسه ما اتعملش (محتاج الشجرة): فحص بقاء الرموز بعد `olddefconfig` —
  الرموز الغايبة من شجرة 4.19 دي (مفككات SquashFS وUVC/UAC2 وأبناء
  NFT_* وMAC80211_LEDS) هتظهر بس لما آباؤها يشتغلوا؛ وأي رمز يختفي
  بعد كده يبقى فجوة شجرة تتسجل، ما تتفرضش.

### بوابات البناء والتحقق اللي تتضاف للـ workflow

1. **خطوة دمج الفراجمنت**: الإضافة بعد `ksu.config`؛ وفشل البناء لو
   ملف الفراجمنت مش موجود.
2. **بوابة بقاء olddefconfig**: بعد الدمج، التأكد إن كل رمز في
   الفراجمنت موجود بقيمته المقصودة في `out/.config`؛ وطباعة وفشل
   عند أي رمز سقط أو اتغير (فجوة اعتماديات).
3. **بوابة الإخفاء**: التأكد من `KSU=y` و`KSU_MANUAL_HOOK=y` و
   `KSU_SUSFS=y` وكل خصائص SUSFS الفرعية `=y` و
   `KSU_SUSFS_ENABLE_LOG` مش شغال و`KPROBES` مش شغال (نسخة safe).
4. **تسمية النسخة**: اسم الزip/الريليز لازم يحمل `SAFE` أو `MAX`
   عشان نسخة تجريبية ما تتلخبطش مع اليومية أبدًا.
5. **أرتيفاكت الكونفيج**: رفع `out/.config` النهائي مع الريليز
   للتدقيق (وSHA256SUMS زي ما هو مخطط).
6. **قبول الجهاز** (نفس المعايير، لكل نسخة): إقلاع للانشر، فك تشفير
   /data وتصفح/نسخ التخزين الداخلي في الريكفري، مدير KSUN شغال،
   حالة SUSFS في BRENE طبيعية، SELinux Enforcing، فحص سريع واي
   فاي/كاميرا/قلم/شبكة. نسخة max بتضيف: MTP لسه شغال، الهوت سبوت/
   VPN/قواعد AFWall سليمة، الواي فاي الداخلي وWi-Fi Calling سليمين،
   mass-storage يتجرب بصورة ملف تجريبية بس، واختبار تركيب SquashFS
   بصورة عينة.

### الرجوع

زي ما هو: باك أب boot/dtbo يرجع بالريكفري/Odin. الفراجمنتات وقت
بناء بس؛ مفيش حالة على الجهاز تتنضف.
