# Wonev Shops | Multi-Framework Installation Guide / Çoklu Framework Kurulum Rehberi

**Version / Sürüm:** 1.0.0  
**Supported frameworks / Desteklenen framework'ler:** QBCore · ESX Legacy · Qbox  
**UI languages / Arayüz dilleri:** Turkish (`tr`) · English (`en`)

> **TR:** Bu rehber **multi-framework** sürümü içindir. `fxmanifest.lua` içinde `server/bridge.lua` bulunmalıdır. Eski `v1.1.0` QBCore-only arşiviyle karıştırmayın.  
> **EN:** This guide covers the **multi-framework** release. `fxmanifest.lua` must load `server/bridge.lua`. Do not confuse it with the older QBCore-only `v1.1.0` archive.

---

## 🇹🇷 Türkçe — Kurulum

### 1. Desteklenen sistemler

| Framework (`Config.Framework`) | Envanter (`Config.Inventory`) | Etkileşim (`Config.Target`) |
|---|---|---|
| QBCore — `qb` | `qb-inventory` / `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |
| ESX Legacy — `esx` | ESX yerleşik — `esx` / `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |
| Qbox — `qbox` | `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |

**Not:** İlgili framework ve seçtiğin envanterin düzgün kurulmuş olması gerekir. `ox_target` seçildiğinde bağımlılıklarının da çalışması gerekir. `drawtext` modu harici target gerektirmez. `standalone` desteği bulunmaz.

### 2. Dosyaları sunucuya yerleştir

1. Mevcut `wonev-shops` klasörünün yedeğini al.
2. ZIP içindeki **`wonev-shops/`** klasörünü `resources/[local]/wonev-shops/` konumuna kopyala.
3. Klasörde `fxmanifest.lua`, `client/client.lua`, `server/bridge.lua`, `server/server.lua`, `shared/config.lua`, `shared/locales.lua` ve `ui/` bulunduğunu doğrula.
4. `wonev-shops/shared/config.lua` dosyasını aç. Kullandığın framework, envanter, etkileşim ve dili seç.

### 3. Temel ayarlar

```lua
-- FRAMEWORK OPTIONS: Select exactly one framework.
-- Config.Framework = 'qb'   -- QBCore
-- Config.Framework = 'esx'  -- ESX Legacy
-- Config.Framework = 'qbox' -- Qbox
Config.Framework = 'esx'

-- INVENTORY OPTIONS: Match your server's inventory.
-- Config.Inventory = 'auto'         -- Framework default
-- Config.Inventory = 'qb-inventory' -- QBCore only
-- Config.Inventory = 'esx'          -- ESX built-in inventory
-- Config.Inventory = 'ox_inventory' -- Compatible QBCore / ESX / Qbox
Config.Inventory = 'esx'

-- INTERACTION OPTIONS: Choose one target method.
-- Config.Target = 'qb-target' -- qb-target
-- Config.Target = 'ox_target' -- ox_target
-- Config.Target = 'drawtext'  -- Built-in E/G interaction
Config.Target = 'ox_target'

-- LANGUAGE OPTIONS: 'tr' or 'en'.
Config.Locale = 'tr'
```

`Config.Inventory = 'auto'` şu varsayılanları kullanır: **QBCore → qb-inventory**, **ESX → yerleşik ESX**, **Qbox → ox_inventory**. Sunucunda farklı envanter kullanıyorsan ilgili değeri açıkça seç.

### 4. `server.cfg` başlatma sırası

**QBCore + qb-inventory + qb-target:**

```cfg
ensure qb-core
ensure qb-inventory
ensure qb-target
ensure wonev-shops
```

**ESX Legacy + yerleşik envanter + ox_target:**

```cfg
ensure es_extended
ensure ox_target
ensure wonev-shops
```

**ESX Legacy + ox_inventory + ox_target:**

```cfg
ensure es_extended
ensure ox_inventory
ensure ox_target
ensure wonev-shops
```

**Qbox + ox_inventory + ox_target:**

```cfg
ensure ox_lib
ensure qbx_core
ensure ox_inventory
ensure ox_target
ensure wonev-shops
```

**Önemli:** Bunlar yalnızca gerekli resource'ları özetleyen örneklerdir. Framework ve target bağımlılıklarının kendi kurulum sırasını koru. `drawtext` seçersen target satırına ihtiyaç yok; `qb-target` veya `ox_target` seçersen ilgili resource önce başlatılmalıdır.

### 5. Ürünleri ve görselleri kur

- Script `shared/config.lua` içindeki `Config.Interaction` verisinden ürünleri ve fiyatları okur. **`item_name` değeri envanter kayıtlarıyla birebir aynı olmalıdır.**
- Örnek ürün tanımları: `setup/items_qbcore.lua`, `setup/items_esx_legacy.sql`, `setup/items_ox_inventory.lua`. Bunlar örnek ekleme dosyalarıdır; mevcut kayıtlarla birleştir, aynı ürünü iki kere kaydetme.
- ESX SQL örneği `items(name, label, weight, rare, can_remove)` sütunlarını varsayar. **SQL çalıştırmadan önce kendi ESX tablonun şemasını kontrol et.**
- Envanter ikonları: `item-images/png/<item_name>.png`. `qb-inventory` için genellikle `qb-inventory/html/images/`, `ox_inventory` için `ox_inventory/web/images/`; ESX yerleşik envanterin kullandığı UI'a göre yol değişebilir.
- Market NUI görselleri `wonev-shops/ui/assets/<item_name>.webp` konumundadır ve ZIP'e dahildir. Eksik dosyalar için `no-image.webp` yedeği bulunur.
- Bu sürümde ayrı market stok SQL tablosu gerekmiyor. Framework/Envanterin kendi veritabanı kurulumunu yine tamamlamalısın.

### 6. Market NPC, raf ve harita blipleri

- `Config.Interaction` bölümünden raf modelini, ürün isimlerini ve fiyatlarını düzenle.
- `Config.pedLocations` bölümünden kasiyer NPC konumlarını düzenle.
- `Config.Blips.Enabled = true` ile mağaza işaretlerini göster; `false` ile gizle. `Sprite`, `Color`, `Scale` ve `Name` değerlerini değiştirebilirsin.
- Tek bir kasiyer için `blip = false` veya `blipName = '24/7 Market'` ayarı kullanılabilir.
- Mesafe ve tarama süreleri `Config.Performance` içindedir. Gerekmedikçe varsayılanları değiştirme.

### 7. Başlat ve test et

1. Konsolda `ensure wonev-shops` (zaten çalışıyorsa `restart wonev-shops`) çalıştır.
2. F8 ve sunucu konsolunda script hatası olmadığını kontrol et.
3. Markete gidip raf etkileşimini aç; yalnızca ilgili raftaki ürünler görünmeli.
4. Kasiyere gidip **nakit ve banka** ile ayrı ayrı deneme alışverişi yap.
5. **0 para**, **dolu envanter**, **geçersiz ürün/miktar** ve **kasadan uzakta ödeme** senaryolarında para/ürün değişmediğini doğrula.
6. Menü kapanınca fare odağının geri geldiğini; resource yeniden başlayınca ekstra NPC ve target oluşmadığını kontrol et.
7. Mümkünse iki oyuncuyla aynı anda alışverişi dene.

### 8. Sık karşılaşılan sorunlar

| Sorun | Kontrol |
|---|---|
| Script açılmıyor | `fxmanifest.lua`, `Config.Framework`, `Config.Inventory`, framework ve envanter resource adları |
| Target görünmüyor | `Config.Target`, ilgili target'ın başlatılması, yakınındaki model ve mesafe |
| Ürün bulunamadı | `item_name` ile envanter item ID'sinin tam eşleşmesi |
| Görseller yok | `ui/assets/<item_name>.webp` ve envanterin PNG görsel yolu |
| Envanterde yer yok | Envanter kapasitesi, item ağırlığı/limiti; `Config.DebugInventory = true` ile konsol kaydı |
| Haritada market yok | `Config.Blips.Enabled`, `Config.pedLocations` ve oyuncunun harita görünürlüğü |

**Güvenlik notu:** Alışverişin item/fiyat doğrulaması sunucudadır. Bununla birlikte para kesme ve envantere ürün verme tek bir atomik veritabanı işlemi değildir. Ödeme sırasında kaynak çökmesi veya envanter işleminin başarısız olması gibi durumları canlı sunucudan önce test et. Kalan kritik işlem kayıtlarını yönetici olarak kontrol et.

---

## 🇬🇧 English — Installation

### 1. Supported configurations

| Framework (`Config.Framework`) | Inventory (`Config.Inventory`) | Interaction (`Config.Target`) |
|---|---|---|
| QBCore — `qb` | `qb-inventory` / `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |
| ESX Legacy — `esx` | Built-in ESX — `esx` / `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |
| Qbox — `qbox` | `ox_inventory` | `qb-target`, `ox_target`, `drawtext` |

The selected framework and inventory must be installed and running. Install any dependencies required by your chosen target resource. `drawtext` does not require an external target resource. Standalone mode is not supported.

### 2. Install the resource

1. Back up your existing `wonev-shops` folder.
2. Copy **`wonev-shops/`** from the ZIP into `resources/[local]/wonev-shops/`.
3. Verify that `fxmanifest.lua`, `client/client.lua`, `server/bridge.lua`, `server/server.lua`, `shared/config.lua`, `shared/locales.lua`, and `ui/` are present.
4. Open `wonev-shops/shared/config.lua` and select your framework, inventory, target method, and locale.

### 3. Configuration examples

**QBCore + qb-inventory + qb-target:**

```lua
Config.Framework = 'qb'
Config.Inventory = 'qb-inventory'
Config.Target = 'qb-target'
Config.Locale = 'en'
```

**ESX Legacy + built-in inventory + ox_target:**

```lua
Config.Framework = 'esx'
Config.Inventory = 'esx'
Config.Target = 'ox_target'
Config.Locale = 'en'
```

**Qbox + ox_inventory + ox_target:**

```lua
Config.Framework = 'qbox'
Config.Inventory = 'ox_inventory'
Config.Target = 'ox_target'
Config.Locale = 'en'
```

You may also choose `Config.Inventory = 'auto'`: it resolves to **qb-inventory** for QBCore, **built-in ESX** for ESX, and **ox_inventory** for Qbox. If you use another supported inventory, select it explicitly.

### 4. Set your `server.cfg` load order

**QBCore + qb-inventory + qb-target:**

```cfg
ensure qb-core
ensure qb-inventory
ensure qb-target
ensure wonev-shops
```

**ESX Legacy + native inventory + ox_target:**

```cfg
ensure es_extended
ensure ox_target
ensure wonev-shops
```

**ESX Legacy + ox_inventory + ox_target:**

```cfg
ensure es_extended
ensure ox_inventory
ensure ox_target
ensure wonev-shops
```

**Qbox + ox_inventory + ox_target:**

```cfg
ensure ox_lib
ensure qbx_core
ensure ox_inventory
ensure ox_target
ensure wonev-shops
```

These are minimal examples, **not complete framework recipes**. Keep each dependency's required startup order. When using `drawtext`, no target resource is required; when using `qb-target` or `ox_target`, ensure it starts before Wonev Shops.

### 5. Register items and install images

- Product IDs and prices are configured under `Config.Interaction` in `shared/config.lua`. Each **`item_name` must exactly match the inventory item ID**.
- Item-definition templates are included in `setup/items_qbcore.lua`, `setup/items_esx_legacy.sql`, and `setup/items_ox_inventory.lua`. Merge these into your existing definitions and avoid duplicate item registrations.
- The ESX SQL example assumes the columns `items(name, label, weight, rare, can_remove)`; **check your database schema before running it**.
- Inventory icons: `item-images/png/<item_name>.png`. Typical locations: `qb-inventory/html/images/` for qb-inventory and `ox_inventory/web/images/` for ox_inventory. The path for built-in ESX inventory depends on your UI.
- Shop NUI images are already included at `wonev-shops/ui/assets/<item_name>.webp`, with `no-image.webp` as the fallback.
- No additional shop-stock SQL table is required by this build. Your framework/inventory database must still be configured correctly.

### 6. Configure stores and map markers

- Edit shelf models, products, and prices in `Config.Interaction`.
- Edit cashier NPC coordinates in `Config.pedLocations`.
- Set `Config.Blips.Enabled` to `true` or `false` to toggle shop markers. Customize `Sprite`, `Color`, `Scale`, and `Name` as needed.
- Optionally set `blip = false` or `blipName = '24/7 Market'` on individual cashier locations.
- Distance and scan interval settings are available under `Config.Performance`; keep defaults unless necessary.

### 7. Start and verify

1. Run `ensure wonev-shops` in the server console, or `restart wonev-shops` if it is already running.
2. Verify that neither the server console nor F8 shows script errors.
3. Test shelf interactions: only products assigned to that shelf should appear.
4. Test **cash** and **bank** payments separately at the cashier.
5. Verify that **insufficient balance**, **full inventory**, **invalid item/quantity**, and **remote checkout** do not result in unintended money or item changes.
6. Confirm that closing the menu releases mouse focus and restarting the resource does not duplicate NPCs or targets.
7. If possible, test simultaneous purchases with two players.

### 8. Troubleshooting

| Issue | Check |
|---|---|
| Resource fails to start | `fxmanifest.lua`, `Config.Framework`, `Config.Inventory`, framework/inventory resource names |
| Target does not appear | `Config.Target`, target resource startup, nearby model and interaction range |
| Item not found | Exact match between `item_name` and inventory item identifier |
| Images missing | `ui/assets/<item_name>.webp` and the relevant inventory PNG path |
| Not enough inventory space | Inventory capacity, item weight/limits; set `Config.DebugInventory = true` to inspect server logs |
| Map blips missing | `Config.Blips.Enabled`, `Config.pedLocations`, map display behavior |

**Security note:** Products and prices are validated on the server, but money deduction and inventory delivery are not a single atomic database transaction. Test failures such as resource crashes or inventory errors before using the resource on a live server; review unresolved transactions as an administrator.

---

### Support & release notes / Destek ve yayın notları

- This README is intended for the **multi-framework `v2.0.0` archive**, not for the QBCore-only `v1.1.0` package.
- Framework/inventory compatibility described here is implemented through `server/bridge.lua`; final end-to-end testing must be performed on your own server and matching framework versions.
- This documentation update changes only the README files and short **English** configuration comments. Gameplay, NUI, payments, and inventory logic are not otherwise modified.


-- Wonev Shops  consumables example (reference only)
-- Replace ONLY the Config.Consumables section if you deliberately want a complete block.
-- Recommended: use qb-smallresources-consumables.lua instead to preserve other item settings.
-- math.random values are evaluated at resource start, NOT each item use.

local WonevUseCustomModels = false

Config.Consumables.custom = Config.Consumables.custom or {}
Config.Consumables.eat = Config.Consumables.eat or {}

local foods = {
    ['chips'] = { label = 'Cips', gta = 'prop_cs_crisps_01', custom = 'wonev_chips', group = 'packet', hunger = 16, ms = 4500 },
    ['pringles'] = { label = 'Pringles', gta = 'prop_ld_snack_01', custom = 'wonev_pringles', group = 'packet', hunger = 20, ms = 4500 },
    ['cookies'] = { label = 'Cookies', gta = 'prop_choc_pq', custom = 'wonev_cookies', group = 'chocolate', hunger = 16, ms = 4000 },
    ['crackers'] = { label = 'Kraker', gta = 'prop_ld_snack_01', custom = 'wonev_crackers', group = 'packet', hunger = 13, ms = 4000 },
    ['gummy'] = { label = 'Jelibon', gta = 'prop_choc_pq', custom = 'wonev_gummy', group = 'packet', hunger = 12, ms = 4000 },
    ['peanuts'] = { label = 'Tuzlu Fistik', gta = 'prop_cs_crisps_01', custom = 'wonev_peanuts', group = 'packet', hunger = 20, ms = 4000 },
    ['strawberry_donut'] = { label = 'Cilekli Donut', gta = 'prop_amb_donut', custom = 'wonev_strawberry_donut', group = 'donut', hunger = 18, ms = 5000 },
    ['chocolate_donut'] = { label = 'Cikolatali Donut', gta = 'prop_donut_02', custom = 'wonev_chocolate_donut', group = 'donut', hunger = 20, ms = 5000 },
    ['lemon_donut'] = { label = 'Limonlu Donut', gta = 'prop_amb_donut', custom = 'wonev_lemon_donut', group = 'donut', hunger = 18, ms = 5000 },
    ['tosti'] = { label = 'Tost', gta = 'prop_sandwich_01', custom = 'wonev_tosti', group = 'sandwich', hunger = 30, ms = 6000 },
    ['sandwich'] = { label = 'Sandvic', gta = 'prop_sandwich_01', custom = 'wonev_sandwich', group = 'sandwich', hunger = 30, ms = 6000 },
    ['sandwich_chicken_club'] = { label = 'Tavuklu Club Sandvic', gta = 'prop_sandwich_01', custom = 'wonev_sandwich_chicken_club', group = 'sandwich', hunger = 38, ms = 6500 },
    ['sandwich_beef_cheddar'] = { label = 'Etli Cheddar Sandvic', gta = 'prop_sandwich_01', custom = 'wonev_sandwich_beef_cheddar', group = 'sandwich', hunger = 42, ms = 6500 },
    ['sandwich_tuna'] = { label = 'Ton Balikli Sandvic', gta = 'prop_sandwich_01', custom = 'wonev_sandwich_tuna', group = 'sandwich', hunger = 36, ms = 6000 },
    ['sandwich_caprese'] = { label = 'Caprese Sandvic', gta = 'prop_sandwich_01', custom = 'wonev_sandwich_caprese', group = 'sandwich', hunger = 35, ms = 6000 },
    ['twerks_candy'] = { label = 'Twerks', gta = 'prop_choc_ego', custom = 'wonev_twerks_candy', group = 'chocolate', hunger = 16, ms = 4000 },
    ['snikkel_candy'] = { label = 'Snikkel', gta = 'prop_choc_meto', custom = 'wonev_snikkel_candy', group = 'chocolate', hunger = 17, ms = 4000 },
    ['dark_chocolate'] = { label = 'Bitter Cikolata', gta = 'prop_choc_meto', custom = 'wonev_dark_chocolate', group = 'chocolate', hunger = 15, ms = 4500 },
    ['wafer_bar'] = { label = 'Gofret', gta = 'prop_choc_ego', custom = 'wonev_wafer_bar', group = 'chocolate', hunger = 16, ms = 4500 },
    ['hazelnut_chocolate'] = { label = 'Findikli Cikolata', gta = 'prop_choc_meto', custom = 'wonev_hazelnut_chocolate', group = 'chocolate', hunger = 19, ms = 4500 },
    ['choco_cookies'] = { label = 'Cikolatali Kurabiye', gta = 'prop_choc_pq', custom = 'wonev_choco_cookies', group = 'chocolate', hunger = 18, ms = 4500 },
}

local placement = {
    packet    = { bone = 60309, coords = vector3(0.03, 0.00, -0.03), rotation = vector3(0.0, 0.0, 45.0) },
    chocolate = { bone = 18905, coords = vector3(0.10, 0.03, 0.01), rotation = vector3(-15.0, 15.0, 15.0) },
    donut     = { bone = 18905, coords = vector3(0.12, 0.04, 0.01), rotation = vector3(-30.0, 5.0, 60.0) },
    sandwich  = { bone = 18905, coords = vector3(0.12, 0.04, 0.01), rotation = vector3(-35.0, 15.0, 60.0) },
}

for itemName, food in pairs(foods) do
    -- Ayni item hem eat hem custom olmasin.
    Config.Consumables.eat[itemName] = nil

    local hand = placement[food.group]
    Config.Consumables.custom[itemName] = {
        progress = { label = food.label .. ' yeniyor...', time = food.ms },
        animation = {
            animDict = 'mp_player_inteat@burger',
            anim = 'mp_player_int_eat_burger',
            flags = 49
        },
        prop = {
            model = WonevUseCustomModels and food.custom or food.gta,
            bone = hand.bone,
            coords = hand.coords,
            rotation = hand.rotation
        },
        replenish = {
            type = 'Hunger',
            replenish = food.hunger,
            isAlcohol = false,
            event = false,
            server = false
        }
    }
end
