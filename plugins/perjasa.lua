-- ============================================================
-- 0. GLOBAL INIT
-- ============================================================
math.randomseed(os.time() + (os.clock() * 1000))
-- Panggil beberapa kali untuk "memanaskan" RNG
for _ = 1, 10 do math.random() end

-- ============================================================
-- 1. MENU ENGINE, AUTO-REGISTER & RATE LIMITER
-- ============================================================
local OWNER_JID = "YOUR_LID_HERE@lid"
local category_order = {
    "🛠️ Core", 
    "🧰 Utility", 
    "🖼️ Media",
    "🎮 Fun & Games", 
    "💰 Ekonomi",
    "🏦 Bank",
    "📈 Investasi",
    "🪙 Crypto"
}

local menu_data = {}
for _, cat in ipairs(category_order) do
    menu_data[cat] = {}
end

-- Sistem Rate Limit (Anti-Spam)
local user_cooldowns = {}
local GLOBAL_COOLDOWN = 3 -- Cooldown 3 detik per user untuk semua command

-- Random Delay Anti-Zucc (3-6 detik)
local function random_delay()
    local delay = 3 + math.random() * 3 -- 3.0 - 6.0 detik
    os.execute("sleep " .. string.format("%.1f", delay))
end

local function add_cmd(name, category, desc, handler)
    if menu_data[category] then
        table.insert(menu_data[category], { name = name, desc = desc })
    end
    
    -- Membungkus handler asli dengan Anti-Spam + Random Delay
    local rate_limited_handler = function(ctx)
        local now = os.time()
        local last_used = user_cooldowns[ctx.Sender] or 0
        
        if now - last_used < GLOBAL_COOLDOWN then
            -- Jika user spam, bot hanya akan bereaksi "jam pasir" tanpa membalas teks
            ctx:React("⏳")
            return 
        end
        
        -- Catat waktu penggunaan terakhir
        user_cooldowns[ctx.Sender] = now
        
        -- Random delay 3-6 detik sebelum eksekusi (anti-zucc)
        random_delay()
        
        -- Jalankan perintah
        handler(ctx)
    end

    export(name, rate_limited_handler)
end

-- ============================================================
-- HELPER: format_time (BUGFIX — sebelumnya tidak ada)
-- ============================================================
local function format_time(seconds)
    if seconds <= 0 then return "0 detik" end
    local days = math.floor(seconds / 86400)
    seconds = seconds % 86400
    local hours = math.floor(seconds / 3600)
    seconds = seconds % 3600
    local mins = math.floor(seconds / 60)
    local secs = seconds % 60

    local parts = {}
    if days > 0 then table.insert(parts, days .. " hari") end
    if hours > 0 then table.insert(parts, hours .. " jam") end
    if mins > 0 then table.insert(parts, mins .. " menit") end
    if secs > 0 then table.insert(parts, secs .. " detik") end
    return table.concat(parts, " ")
end

-- ============================================================
-- STORAGE UTILS: FOREX (Mata Uang Asing)
-- ============================================================
local FOREX_FILE = "forex_market.json"

-- Mengambil harga pasar mata uang saat ini (Berfluktuasi)
local function update_forex_market()
    local file = io.open(FOREX_FILE, "r")
    local market = {}
    
    if not file then
        -- Initial Forex Setup (Base: IDR / Rupiah)
        market = {
            last_update = os.time(),
            currencies = {
                USD = { name = "US Dollar", price = 15500, volatility = 0.005, trend = 0.0001, symbol = "$" },
                EUR = { name = "Euro", price = 16800, volatility = 0.006, trend = -0.0001, symbol = "€" },
                JPY = { name = "Japanese Yen", price = 105, volatility = 0.008, trend = 0.0002, symbol = "¥" },
                GBP = { name = "British Pound", price = 19500, volatility = 0.007, trend = -0.0002, symbol = "£" },
                SGD = { name = "Singapore Dollar", price = 11500, volatility = 0.004, trend = 0.0001, symbol = "S$" }
            }
        }
    else
        market = json.decode(file:read("*a"))
        file:close()
    end

    local now = os.time()
    -- Market update interval: 30 detik (Forex lebih stabil dari crypto/saham)
    if now - market.last_update >= 30 then
        local steps = math.floor((now - market.last_update) / 30)
        if steps > 20 then steps = 20 end -- Cap simulasi maksimal 10 menit idle

        for i = 1, steps do
            for code, currency in pairs(market.currencies) do
                local fluctuation = (math.random() * currency.volatility * 2) - currency.volatility
                local change = currency.trend + fluctuation
                currency.price = math.floor(currency.price * (1 + change))
                
                -- Batas bawah agar mata uang negara besar tidak hancur total
                if currency.price < 50 then currency.price = 50 end 
            end
        end
        market.last_update = now
        
        local wf = io.open(FOREX_FILE, "w")
        if wf then wf:write(json.encode(market)); wf:close() end
    end
    return market
end

-- ============================================================
-- STORAGE UTILS: VOTE DELIST
-- ============================================================
local VOTE_FILE = "delist_votes.json"

local function load_votes()
    local file = io.open(VOTE_FILE, "r")
    if not file then return {} end
    local content = file:read("*a")
    file:close()
    return json.decode(content)
end

local function save_votes(data)
    local file = io.open(VOTE_FILE, "w")
    if not file then return false end
    file:write(json.encode(data))
    file:close()
    return true
end

-- ============================================================
-- 2. CORE COMMANDS
-- ============================================================
add_cmd("menu", "🛠️ Core", "Menampilkan daftar semua perintah", function(ctx)
    ctx:React("📋")
    local msg = "╔══════════════════════╗\n"
    msg = msg .. "║  🤖 Whatskel Bot v2  ║\n"
    msg = msg .. "╚══════════════════════╝\n\n"
    msg = msg .. "Halo, *" .. ctx.SenderName .. "*! 👋\n"
    msg = msg .. "Berikut adalah daftar perintah yang tersedia:\n\n"

    for _, cat in ipairs(category_order) do
        local commands = menu_data[cat]
        if #commands > 0 then
            msg = msg .. "*" .. cat .. "*\n"
            for _, cmd in ipairs(commands) do
                msg = msg .. "▸ " .. ctx.Prefix .. cmd.name .. " - " .. cmd.desc .. "\n"
            end
            msg = msg .. "\n"
        end
    end
    msg = msg .. "📌 _Gunakan " .. ctx.Prefix .. "<perintah> untuk menggunakan bot._\n"
    msg = msg .. "⏱️ _Delay 3-6 detik per command (anti-ban)_"
    ctx:Reply(msg)
end)

add_cmd("ping", "🛠️ Core", "Cek status respon bot", function(ctx)
    ctx:React("🏓")
    ctx:ReplyQuote("Pong! 🏓\nBot aktif dan berjalan lancar.\nVersi: *v2.0 Advanced*")
end)

-- ============================================================
-- 3. UTILITY COMMANDS
-- ============================================================
add_cmd("echo", "🧰 Utility", "Bot akan mengulangi pesanmu", function(ctx)
    local text = ctx.Args
    if text == "" then return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "echo <teks>") end
    ctx:React("✅")
    ctx:ReplyQuote(text)
end)

add_cmd("kalkulator", "🧰 Utility", "Hitung matematika dasar (ex: 2+2*3)", function(ctx)
    local expr = ctx.Args
    if expr == "" then return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "kalkulator 2+2*3") end
    if string.match(expr, "^[%d%.%+%-%*/%(%)%s]+$") == nil then
        return ctx:ReplyQuote("Ekspresi tidak valid. Hanya boleh angka dan operator +-*/()")
    end
    local fn, err = load("return " .. expr)
    if not fn then return ctx:ReplyQuote("Ekspresi tidak valid.") end
    local ok, result = pcall(fn)
    if not ok or type(result) ~= "number" then return ctx:ReplyQuote("Gagal menghitung ekspresi.") end
    ctx:React("🧮")
    ctx:ReplyQuote("Hasil dari " .. expr .. "\n= *" .. tostring(result) .. "*")
end)

add_cmd("hitungkata", "🧰 Utility", "Menghitung jumlah kata", function(ctx)
    local text = ctx.Args
    if text == "" then return ctx:ReplyQuote("Kirimkan teks yang ingin dihitung.") end
    local _, count = string.gsub(text, "%S+", "")
    ctx:React("📝")
    ctx:ReplyQuote("Teks tersebut memiliki *" .. count .. "* kata.")
end)

add_cmd("kapital", "🧰 Utility", "Ubah teks menjadi kapital", function(ctx)
    if ctx.Args == "" then return ctx:ReplyQuote("Teksnya mana?") end
    ctx:React("🔠")
    ctx:ReplyQuote(string.upper(ctx.Args))
end)

-- ============================================================
-- 4. MEDIA COMMANDS (Patched for Privacy)
-- ============================================================
local function handle_stiker(ctx)
    local path = ""
    if type(ctx.DownloadMedia) == "function" and ctx.HasMedia then
        path = ctx:DownloadMedia()
    elseif type(ctx.DownloadQuotedMedia) == "function" and ctx.HasQuotedMedia then
        path = ctx:DownloadQuotedMedia()
    end

    if not path or path == "" then
        ctx:React("❓")
        ctx:ReplyQuote("Kirim gambar dengan caption *" .. ctx.Prefix .. "stiker* atau reply gambar!")
        return
    end

    ctx:React("🏷️")
    local err = ctx:ReplySticker(path)
    if err then ctx:ReplyQuote("Gagal kirim stiker: " .. err) end
end

add_cmd("stiker", "🖼️ Media", "Jadikan gambar/reply gambar sebagai stiker", handle_stiker)
add_cmd("s", "🖼️ Media", "Alias untuk fitur stiker", handle_stiker)

-- ============================================================
-- INFO SYSTEM (Unix & Windows NT)
-- ============================================================
local function get_specs()
    local ok, popen = pcall(function() return io.popen end)
    if not ok or popen == nil then return nil end

    local function run(cmd)
        local okRun, handle = pcall(io.popen, cmd)
        if not okRun or handle == nil then return "N/A" end
        local result = handle:read("*a") or "N/A"
        handle:close()
        return result:gsub("^%s+", ""):gsub("%s+$", "")
    end

    local is_windows = package.config:sub(1,1) == '\\'
    if is_windows then
        return { os = run("ver"), cpu = run("echo %NUMBER_OF_PROCESSORS% Cores"), mem = "Task Manager", uptime = "Task Manager" }
    else
        return { os = run("uname -srm"), cpu = run("nproc") .. " Cores", mem = run("free -h | awk '/^Mem:/ {print $3\"/\"$2}'"), uptime = run("uptime -p") }
    end
end

add_cmd("info", "🛠️ Core", "Menampilkan info chat & server bot", function(ctx)
    ctx:React("📊")
    local msg = "📊 *Chat Info*\n\n"
    msg = msg .. "👤 Pengirim: " .. ctx.SenderName .. "\n"
    msg = msg .. "🆔 JID: " .. ctx.Sender .. "\n"
    msg = msg .. "💬 Chat ID: " .. ctx.Chat .. "\n"
    msg = msg .. "🏘️ Tipe: " .. (ctx.IsGroup and "Grup" or "Chat Pribadi") .. "\n"

    local specs = get_specs()
    msg = msg .. "\n🖥️ *Server Specs:*\n"
    if specs then
        msg = msg .. "▸ OS: " .. specs.os .. "\n▸ CPU: " .. specs.cpu .. "\n▸ RAM: " .. specs.mem .. "\n▸ Uptime: " .. specs.uptime
    end
    ctx:Reply(msg)
end)

-- ============================================================
-- 5. FUN & GAMES
-- ============================================================
add_cmd("suit", "🎮 Fun & Games", "Main batu/gunting/kertas", function(ctx)
    local user_pick = string.lower(ctx.Args)
    local valid = {batu = true, gunting = true, kertas = true}
    if not valid[user_pick] then return ctx:ReplyQuote("Ketik " .. ctx.Prefix .. "suit batu/gunting/kertas") end

    local bot_choices = {"batu", "gunting", "kertas"}
    local bot_pick = bot_choices[math.random(1, 3)]

    local msg = "Kamu: *" .. user_pick .. "*\nBot: *" .. bot_pick .. "*\n\n"
    if user_pick == bot_pick then msg = msg .. "🤝 Seri!"
    elseif (user_pick == "batu" and bot_pick == "gunting") or (user_pick == "gunting" and bot_pick == "kertas") or (user_pick == "kertas" and bot_pick == "batu") then
        msg = msg .. "🎉 Kamu Menang!"
    else msg = msg .. "💀 Kamu Kalah!" end
    
    ctx:React("🎮")
    ctx:ReplyQuote(msg)
end)

add_cmd("quotes", "🎮 Fun & Games", "Kutipan motivasi/acak", function(ctx)
    local quotes_list = {
        "Hiduplah seolah engkau mati besok. Belajarlah seolah engkau hidup selamanya. - Mahatma Gandhi",
        "Waktu yang kamu nikmati untuk dibuang bukanlah waktu yang terbuang. - John Lennon",
        "Kesuksesan adalah guru yang buruk. Ia menggoda orang pintar untuk berpikir bahwa mereka tidak bisa kalah. - Bill Gates",
        "Merayakan kesuksesan tidak masalah, tetapi jauh lebih penting untuk memperhatikan pelajaran dari kegagalan. - Bill Gates",
        "Jika kamu lahir miskin itu bukan salahmu, tetapi jika kamu mati miskin itu adalah salahmu. - Bill Gates",
        "Satu-satunya cara untuk melakukan pekerjaan hebat adalah mencintai apa yang kamu lakukan. - Steve Jobs",
        "Jangan biarkan kemarin mengambil terlalu banyak waktu hari ini. - Will Rogers",
        "Investasi terbaik adalah investasi pada diri sendiri. - Warren Buffett"
    }
    ctx:React("💡")
    ctx:ReplyQuote("💡 _\"" .. quotes_list[math.random(#quotes_list)] .. "\"_")
end)

add_cmd("tebakangka", "🎮 Fun & Games", "Tebak angka 1-10 (reward saldo!)", function(ctx)
    local guess = tonumber(ctx.Args)
    if not guess or guess < 1 or guess > 10 then
        return ctx:ReplyQuote("🎯 *TEBAK ANGKA*\nTebak angka dari 1-10!\n\nCara pakai: " .. ctx.Prefix .. "tebakangka <1-10>\nHadiah: *Rp5.000* jika benar!")
    end

    local answer = math.random(1, 10)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if guess == answer then
        local reward = 5000
        user.saldo = user.saldo + reward
        save_data(data)
        ctx:React("🎉")
        ctx:ReplyQuote("🎯 *TEBAK ANGKA*\n\nAngka: *" .. answer .. "*\nTebakanmu: *" .. guess .. "*\n\n🎉 *BENAR!* Kamu mendapat " .. format_rupiah(reward) .. "!\nSaldo: " .. format_rupiah(user.saldo))
    else
        ctx:React("❌")
        ctx:ReplyQuote("🎯 *TEBAK ANGKA*\n\nAngka: *" .. answer .. "*\nTebakanmu: *" .. guess .. "*\n\n❌ *SALAH!* Coba lagi ya!")
    end
end)

add_cmd("dadu", "🎮 Fun & Games", "Lempar 2 dadu & tebak (ganjil/genap/<angka>)", function(ctx)
    local tebakan = string.lower(ctx.Args)
    if tebakan == "" then
        return ctx:ReplyQuote("🎲 *LEMPAR DADU*\n\nTebak hasil total 2 dadu!\nCara pakai:\n▸ " .. ctx.Prefix .. "dadu ganjil\n▸ " .. ctx.Prefix .. "dadu genap\n▸ " .. ctx.Prefix .. "dadu <angka 2-12>\n\nHadiah:\n▸ Ganjil/Genap benar: *Rp3.000*\n▸ Angka tepat: *Rp15.000*")
    end

    local d1 = math.random(1, 6)
    local d2 = math.random(1, 6)
    local total = d1 + d2
    local is_ganjil = (total % 2 == 1)

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    local header = "🎲 *LEMPAR DADU*\n\nDadu 1: *" .. d1 .. "* | Dadu 2: *" .. d2 .. "*\nTotal: *" .. total .. "* (" .. (is_ganjil and "Ganjil" or "Genap") .. ")\n\n"

    local tebakan_angka = tonumber(tebakan)
    if tebakan_angka then
        if tebakan_angka < 2 or tebakan_angka > 12 then
            return ctx:ReplyQuote("Angka harus antara 2-12!")
        end
        if tebakan_angka == total then
            local reward = 15000
            user.saldo = user.saldo + reward
            save_data(data)
            ctx:React("🎉")
            ctx:ReplyQuote(header .. "🎉 *JACKPOT!* Angka tepat! +" .. format_rupiah(reward) .. "\nSaldo: " .. format_rupiah(user.saldo))
        else
            ctx:React("❌")
            ctx:ReplyQuote(header .. "❌ Tebakanmu *" .. tebakan_angka .. "*, kurang beruntung!")
        end
    elseif tebakan == "ganjil" or tebakan == "genap" then
        local menang = (tebakan == "ganjil" and is_ganjil) or (tebakan == "genap" and not is_ganjil)
        if menang then
            local reward = 3000
            user.saldo = user.saldo + reward
            save_data(data)
            ctx:React("🎉")
            ctx:ReplyQuote(header .. "🎉 *BENAR!* +" .. format_rupiah(reward) .. "\nSaldo: " .. format_rupiah(user.saldo))
        else
            ctx:React("❌")
            ctx:ReplyQuote(header .. "❌ *SALAH!* Kamu tebak *" .. tebakan .. "* tapi hasilnya *" .. (is_ganjil and "ganjil" or "genap") .. "*.")
        end
    else
        ctx:ReplyQuote("Tebakan tidak valid! Gunakan: ganjil / genap / angka 2-12")
    end
end)

-- ============================================================
-- 6. JSON ENGINE (Shared)
-- ============================================================
local json = {}
local function json_escape(s)
    return s:gsub('[%c"\\]', function(c)
        if c == '"' then return '\\"' elseif c == '\\' then return '\\\\'
        elseif c == '\n' then return '\\n' elseif c == '\r' then return '\\r'
        elseif c == '\t' then return '\\t' else return string.format("\\u%04x", string.byte(c)) end
    end)
end
function json.encode(val)
    local t = type(val)
    if t == "string" then return '"' .. json_escape(val) .. '"'
    elseif t == "number" or t == "boolean" then return tostring(val)
    elseif t == "nil" then return "null"
    elseif t == "table" then
        local isArray, n = true, 0
        for k, _ in pairs(val) do
            n = n + 1
            if type(k) ~= "number" then isArray = false end
        end
        if isArray and n > 0 then
            local parts = {}
            for i = 1, n do parts[#parts + 1] = json.encode(val[i]) end
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local parts = {}
            for k, v in pairs(val) do parts[#parts + 1] = '"' .. json_escape(tostring(k)) .. '":' .. json.encode(v) end
            return "{" .. table.concat(parts, ",") .. "}"
        end
    end
    return "null"
end
local function json_decode_value(str, pos)
    pos = str:match("^%s*()", pos)
    local c = str:sub(pos, pos)
    if c == '"' then
        local result, i = {}, pos + 1
        while true do
            local ch = str:sub(i, i)
            if ch == '"' then return table.concat(result), i + 1
            elseif ch == '\\' then
                local nextCh = str:sub(i + 1, i + 1)
                local map = { n = "\n", r = "\r", t = "\t", ['"'] = '"', ['\\'] = '\\', ['/'] = '/' }
                result[#result + 1] = map[nextCh] or nextCh; i = i + 2
            else result[#result + 1] = ch; i = i + 1 end
        end
    elseif c == "{" then
        local obj, i = {}, pos + 1
        i = str:match("^%s*()", i)
        if str:sub(i, i) == "}" then return obj, i + 1 end
        while true do
            local key; key, i = json_decode_value(str, i)
            i = str:match("^%s*:%s*()", i)
            local val; val, i = json_decode_value(str, i)
            obj[key] = val; i = str:match("^%s*()", i)
            local sep = str:sub(i, i)
            if sep == "," then i = i + 1 elseif sep == "}" then return obj, i + 1 end
        end
    elseif c == "[" then
        local arr, i, idx = {}, pos + 1, 1
        i = str:match("^%s*()", i)
        if str:sub(i, i) == "]" then return arr, i + 1 end
        while true do
            local val; val, i = json_decode_value(str, i)
            arr[idx] = val; idx = idx + 1; i = str:match("^%s*()", i)
            local sep = str:sub(i, i)
            if sep == "," then i = i + 1 elseif sep == "]" then return arr, i + 1 end
        end
    elseif str:sub(pos, pos + 3) == "true" then return true, pos + 4
    elseif str:sub(pos, pos + 4) == "false" then return false, pos + 5
    elseif str:sub(pos, pos + 3) == "null" then return nil, pos + 4
    else
        local numStr = str:match("^-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
        return tonumber(numStr), pos + #numStr
    end
end
function json.decode(str)
    if not str or str == "" then return {} end
    local ok, result = pcall(function() return json_decode_value(str, 1) end)
    return (ok and type(result) == "table") and result or {}
end

-- ============================================================
-- 7. EKONOMI & INVESTASI (Storage & Utils)
-- ============================================================
local DATA_FILE = "ekonomi.json"
local MARKET_FILE = "inves.json"
local SAHAM_FILE = "saham.json"
local CRYPTO_FILE = "crypto.json"

-- ============================================================
-- FORMATTER ANGKA & UANG (Auto Singkatan m, bn, t, qd, qt)
-- ============================================================
local function format_angka(n)
    local is_negative = n < 0
    n = math.abs(n)
    
    local result = ""
    if n < 1000000 then
        -- Gunakan format titik standar untuk angka di bawah 1 Juta
        local formatted = tostring(math.floor(n))
        local k
        while true do
            formatted, k = formatted:gsub("^(-?%d+)(%d%d%d)", '%1.%2')
            if k == 0 then break end
        end
        result = formatted
    else
        -- Konversi ke singkatan untuk angka >= 1 Juta
        local format_str = ""
        if n >= 10^18 then
            format_str = string.format("%.2f qt", n / 10^18)
        elseif n >= 10^15 then
            format_str = string.format("%.2f qd", n / 10^15)
        elseif n >= 10^12 then
            format_str = string.format("%.2f t", n / 10^12)
        elseif n >= 10^9 then
            format_str = string.format("%.2f bn", n / 10^9)
        elseif n >= 10^6 then
            format_str = string.format("%.2f m", n / 10^6)
        end
        
        -- Bersihkan desimal .00 agar lebih rapi (misal: 1.00 m -> 1 m)
        result = format_str:gsub("%.00", "")
    end
    
    if is_negative then return "-" .. result end
    return result
end

local function format_rupiah(n)
    if not n then return "Rp0" end
    -- Gunakan minus di depan Rp jika angkanya negatif (misal: -Rp1 m)
    if n < 0 then
        return "-Rp" .. format_angka(math.abs(n))
    end
    return "Rp" .. format_angka(n)
end

local function load_data()
    local file = io.open(DATA_FILE, "r")
    if not file then return {} end
    local content = file:read("*a")
    file:close()
    return json.decode(content)
end

local function save_data(data)
    local file = io.open(DATA_FILE, "w")
    if not file then return false end
    file:write(json.encode(data))
    file:close()
    return true
end

-- SAHAM.JSON — Tracking detail kepemilikan saham
local function load_saham()
    local file = io.open(SAHAM_FILE, "r")
    if not file then return {} end
    local content = file:read("*a")
    file:close()
    return json.decode(content)
end

local function save_saham(data)
    local file = io.open(SAHAM_FILE, "w")
    if not file then return false end
    file:write(json.encode(data))
    file:close()
    return true
end

-- CRYPTO.JSON — Data pasar crypto
local function load_crypto()
    local file = io.open(CRYPTO_FILE, "r")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    return json.decode(content)
end

local function save_crypto(data)
    local file = io.open(CRYPTO_FILE, "w")
    if not file then return false end
    file:write(json.encode(data))
    file:close()
    return true
end

local function get_user(data, jid, name)
    if not data[jid] then
        data[jid] = {
            saldo = 0,
            emas = 0,
            portfolio = {},
            crypto_wallet = {},
            bank = 0,
            last_daily = 0,
            last_kerja = 0,
            last_wdaily = 0,
            last_mdaily = 0,
            last_dividen = 0,
            last_rob = 0,
            donasi = 0,
            last_bank_interest = 0,
            name = name
        }
    else
        data[jid].name = name
        if not data[jid].emas then data[jid].emas = 0 end
        if not data[jid].bank then data[jid].bank = 0 end
        if not data[jid].last_wdaily then data[jid].last_wdaily = 0 end
        if not data[jid].last_mdaily then data[jid].last_mdaily = 0 end
        if not data[jid].last_dividen then data[jid].last_dividen = 0 end
        if not data[jid].last_rob then data[jid].last_rob = 0 end
        if not data[jid].donasi then data[jid].donasi = 0 end
        if not data[jid].last_bank_interest then data[jid].last_bank_interest = 0 end
        if type(data[jid].portfolio) ~= "table" then data[jid].portfolio = {} end
        if type(data[jid].crypto_wallet) ~= "table" then data[jid].crypto_wallet = {} end
    end
    return data[jid]
end

-- ============================================================
-- MARKET ENGINE (Saham)
-- ============================================================
local function update_market()
    local file = io.open(MARKET_FILE, "r")
    local market = {}
    if not file then
        -- Initial Market Setup
        market = {
            last_update = os.time(),
            companies = {
                BUFF = { name = "Berkshire Nusantara", price = 10, volatility = 0.015, trend = 0.08, desc = "Saham andalan Warren Buffett. Dimulai dari harga miring, tapi meroket naik terus tanpa henti.", founder = "Warren Buffett", total_shares = 1000000000 },
                MAKS = { name = "PT Makmur Asli", price = 10000, volatility = 0.005, trend = 0.001, desc = "Saham Bluechip. Lambat tapi pasti.", founder = "SYSTEM", total_shares = 10000 },
                PDI  = { name = "PT PrimaDona Nusa", price = 500, volatility = 0.015, trend = -0.002, desc = "Cukup berisiko, fluktuasi lumayan.", founder = "SYSTEM", total_shares = 50000 },
                BBCA = { name = "Bank Central Asia", price = 3000, volatility = 0.008, trend = 0.002, desc = "Saham Bluechip stabil.", founder = "SYSTEM", total_shares = 20000 }
            }
        }
    else
        market = json.decode(file:read("*a"))
        file:close()
    end

    local now = os.time()
    -- Market update interval: 10 detik
    if now - market.last_update >= 10 then
        local steps = math.floor((now - market.last_update) / 10)
        if steps > 30 then steps = 30 end -- Cap simulasi

        for i = 1, steps do
            for code, comp in pairs(market.companies) do
                local fluctuation = (math.random() * comp.volatility * 2) - comp.volatility
                local change = comp.trend + fluctuation
                comp.price = math.floor(comp.price * (1 + change))
                if comp.price < 50 then comp.price = 50 end -- Lantai kebangkrutan
                if comp.price > 10000000000000 then comp.price = 10000000000000 end -- Ceiling
            end
        end
        market.last_update = now
        
        local wf = io.open(MARKET_FILE, "w")
        if wf then wf:write(json.encode(market)); wf:close() end
    end
    return market
end

-- ============================================================
-- CRYPTO ENGINE
-- ============================================================
local function update_crypto()
    local crypto = load_crypto()
    if not crypto or not crypto.coins then
        crypto = {
            last_update = os.time(),
            coins = {
                BTC  = { name = "Bitcoin",      price = 500000000, volatility = 0.03,  trend = 0.001  },
                ETH  = { name = "Ethereum",     price = 25000000,  volatility = 0.035, trend = 0.0005 },
                SOL  = { name = "Solana",       price = 2500000,   volatility = 0.04,  trend = 0.002  },
                DOGE = { name = "Dogecoin",     price = 5000,      volatility = 0.06,  trend = -0.001 },
                BNB  = { name = "BNB",          price = 10000000,  volatility = 0.025, trend = 0.001  },
                XRP  = { name = "Ripple",       price = 15000,     volatility = 0.04,  trend = 0.0008 },
                ADA  = { name = "Cardano",      price = 12000,     volatility = 0.045, trend = -0.0005},
                PEPE = { name = "Pepe Coin",    price = 50,        volatility = 0.08,  trend = -0.003 },
                SHIB = { name = "Shiba Inu",    price = 30,        volatility = 0.07,  trend = -0.002 },
                AVAX = { name = "Avalanche",    price = 500000,    volatility = 0.04,  trend = 0.0015 }
            }
        }
    end

    local now = os.time()
    if now - crypto.last_update >= 15 then
        local steps = math.floor((now - crypto.last_update) / 15)
        if steps > 40 then steps = 40 end

        for i = 1, steps do
            for code, coin in pairs(crypto.coins) do
                -- Crypto lebih volatile daripada saham
                local fluctuation = (math.random() * coin.volatility * 2) - coin.volatility
                -- Random event: 5% chance harga pump/dump besar
                if math.random(100) <= 5 then
                    fluctuation = fluctuation * 3
                end
                local change = coin.trend + fluctuation
                coin.price = math.floor(coin.price * (1 + change))
                if coin.price < 1 then coin.price = 1 end
                if coin.price > 2000000000 then coin.price = 2000000000 end
            end
        end
        crypto.last_update = now
        save_crypto(crypto)
    end
    return crypto
end

-- ============================================================
-- 8. EKONOMI COMMANDS
-- ============================================================
-- ============================================================
-- 8. EKONOMI COMMANDS
-- ============================================================
add_cmd("saldo", "💰 Ekonomi", "Cek saldo uang, valas, emas, bank & saham", function(ctx)
    -- Fungsi Helper untuk memformat Lembar ke Lot
    local function format_saham(lembar)
        if lembar < 100 then 
            return lembar .. " lbr" 
        end
        
        local lot = math.floor(lembar / 100)
        local sisa_lembar = lembar % 100
        local format_lot = ""
        
        -- Konversi lot menggunakan format_angka agar sama-sama punya singkatan!
        format_lot = format_angka(lot) .. " lot"
        
        if sisa_lembar > 0 then
            return format_lot .. " " .. sisa_lembar .. " lbr"
        end
        return format_lot
    end

    -- Mengambil data ekonomi
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local market = update_market()
    local crypto = update_crypto()
    
    -- Pastikan update_forex_market() sudah ada
    local forex = update_forex_market() 
    
    local msg = "💰 *Aset " .. ctx.SenderName .. "*\n\n"
    msg = msg .. "💵 Saldo (IDR): " .. format_rupiah(user.saldo) .. "\n"
    msg = msg .. "🏦 Bank: " .. format_rupiah(user.bank) .. "\n"
    msg = msg .. "🪙 Emas: " .. format_angka(user.emas) .. " gram\n"

    -- 💱 Portfolio Valas (Uang Asing)
    local total_valas_value = 0
    if type(user.valas) == "table" then
        local ada_valas = false
        msg = msg .. "\n💱 *Valuta Asing (Forex):*\n"
        for kode, jumlah in pairs(user.valas) do
            if jumlah > 0 and forex.currencies[kode] then
                ada_valas = true
                local kurs_saat_ini = forex.currencies[kode].price
                local konversi_idr = jumlah * kurs_saat_ini
                total_valas_value = total_valas_value + konversi_idr
                
                -- Memanggil format_angka pada 'jumlah' valas
                msg = msg .. "▸ " .. forex.currencies[kode].symbol .. format_angka(jumlah) .. " " .. kode .. " (Est: " .. format_rupiah(konversi_idr) .. ")\n"
            end
        end
        if not ada_valas then msg = msg .. "_Tidak ada mata uang asing._\n" end
    end
    
    -- 📈 Portfolio Saham
    local has_saham = false
    local total_saham_value = 0
    msg = msg .. "\n📈 *Portfolio Saham:*\n"
    
    if type(user.portfolio) == "table" then
        for code, lembar in pairs(user.portfolio) do
            if lembar > 0 and market.companies[code] then
                has_saham = true
                local value = lembar * market.companies[code].price
                total_saham_value = total_saham_value + value
                
                local tampilan_saham = format_saham(lembar)
                msg = msg .. "▸ " .. code .. " : " .. tampilan_saham .. " (" .. format_rupiah(value) .. ")\n"
            end
        end
    end
    if not has_saham then msg = msg .. "_Tidak ada saham._\n" end

    -- 🪙 Portfolio Crypto
    local has_crypto = false
    local total_crypto_value = 0
    msg = msg .. "\n🪙 *Wallet Crypto:*\n"
    
    if type(user.crypto_wallet) == "table" then
        for code, amount in pairs(user.crypto_wallet) do
            if amount > 0 and crypto.coins[code] then
                has_crypto = true
                local value = amount * crypto.coins[code].price
                total_crypto_value = total_crypto_value + value
                
                -- Jika punya crypto miliaran (misal Pepe/Shiba), format angkanya. Jika sedikit (Bitcoin), biarkan desimal 4 digit.
                local tampilan_crypto = amount >= 1000000 and format_angka(amount) or string.format("%.4f", amount)
                
                msg = msg .. "▸ " .. code .. " : " .. tampilan_crypto .. " (" .. format_rupiah(value) .. ")\n"
            end
        end
    end
    if not has_crypto then msg = msg .. "_Tidak ada crypto._\n" end

    -- Total Kekayaan
    local total = user.saldo + user.bank + (user.emas * 100000) + total_valas_value + total_saham_value + total_crypto_value
    msg = msg .. "\n💎 *Total Kekayaan: " .. format_rupiah(total) .. "*"

    save_data(data)
    ctx:React("💰")
    ctx:ReplyQuote(msg)
end)

add_cmd("kerja", "💰 Ekonomi", "Kerja cari uang (1 Jam cooldown)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()
    
    if now - user.last_kerja < 3600 then
        local sisa = 3600 - (now - user.last_kerja)
        return ctx:ReplyQuote("⏳ Tunggu *" .. format_time(sisa) .. "* lagi untuk kerja.")
    end

local pekerjaan = {
    -- 🟢 Sangat Aman
    {job = "jadi kasir minimarket", min = 300, max = 700},
    {job = "jadi kurir GrabFood", min = 500, max = 1200},
    {job = "jadi barista hipster", min = 700, max = 1500},
    {job = "jadi content creator", min = 900, max = 2000},

    -- 🔵 Risiko Rendah
    {job = "driver ojol marathon", min = 1200, max = 2500},
    {job = "mining bitcoin di warnet", min = 1500, max = 3000},
    {job = "jual crypto di pinggir jalan", min = 1800, max = 3500},
    {job = "ngoding bug fix freelance", min = 2200, max = 4500},

    -- 🟡 Risiko Sedang
    {job = "jualan NFT seni AI", min = 3000, max = 6000},
    {job = "trading forex", min = -3500, max = 80000},
    {job = "develop smart contract", min = 5000, max = 12000},

    -- 🟠 Berbahaya
    {job = "memasang lampu mercusuar saat badai", min = 15000, max = 35000},
    {job = "memadamkan kebakaran hutan", min = 20000, max = 45000},
    {job = "menjinakkan bom", min = 30000, max = 60000},
    {job = "menambang di zona longsor", min = 35000, max = 70000},

    -- 🔴 Sangat Berbahaya
    {job = "berburu naga", min = 80000, max = 150000},
    {job = "menjelajah black hole", min = 120000, max = 250000},
    {job = "melawan bos terakhir", min = 200000, max = 500000},
    {job = "menyelamatkan bumi dari meteor", min = 500000, max = 1000000}
}
    
    local job = pekerjaan[math.random(#pekerjaan)]
    local reward = math.random(job.min, job.max)
    user.saldo = user.saldo + reward
    user.last_kerja = now
    save_data(data)

    ctx:React("💼")
    ctx:ReplyQuote("💼 Kamu *" .. job.job .. "* dan dapat " .. format_rupiah(reward) .. ".\nSaldo: " .. format_rupiah(user.saldo))
end)

add_cmd("judi", "💰 Ekonomi", "Judi dengan saldomu (.judi <jumlah>)", function(ctx)
    local bet = tonumber(ctx.Args)

    if not bet or bet <= 0 then
        return ctx:ReplyQuote("Contoh: " .. ctx.Prefix .. "judi 10000")
    end

    if bet < 1000 then
        return ctx:ReplyQuote("Minimal taruhan Rp1.000")
    end

    if bet > 500000 then
        return ctx:ReplyQuote("Maksimal taruhan Rp500.000")
    end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if user.saldo < bet then
        return ctx:ReplyQuote("Saldo tidak cukup!\nSaldo: " .. format_rupiah(user.saldo))
    end

    local chance = math.random(100)

    -- 40% menang
    if chance <= 40 then
        local reward = math.floor(bet * 1.8)
        local profit = reward - bet

        user.saldo = user.saldo + profit

        ctx:React("🎉")
        local msg = "🎉 *MENANG!*\n"
        msg = msg .. "Taruhan: " .. format_rupiah(bet) .. "\n"
        msg = msg .. "Hadiah: " .. format_rupiah(reward) .. "\n"
        msg = msg .. "Untung: +" .. format_rupiah(profit) .. "\n\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    else
        user.saldo = user.saldo - bet

        ctx:React("💀")
        local msg = "💀 *KALAH!*\n"
        msg = msg .. "Taruhan: " .. format_rupiah(bet) .. "\n"
        msg = msg .. "Rugi: -" .. format_rupiah(bet) .. "\n\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    end

    save_data(data)
end)

add_cmd("emas", "💰 Ekonomi", "Beli/Jual Emas (Harga Tetap Rp100.000/g)", function(ctx)
    local action, amountStr = ctx.Args:match("^(%a+)%s+(%d+)$")
    local amount = tonumber(amountStr)
    local HARGA_EMAS = 100000

    if not action or not amount or (action ~= "beli" and action ~= "jual") then
        return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "emas beli/jual <jumlah_gram>\nContoh: " .. ctx.Prefix .. "emas beli 5")
    end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local total_harga = amount * HARGA_EMAS

    if action == "beli" then
        if user.saldo < total_harga then return ctx:ReplyQuote("Saldo tidak cukup! Butuh " .. format_rupiah(total_harga)) end
        user.saldo = user.saldo - total_harga
        user.emas = user.emas + amount
        ctx:React("🪙")
        ctx:ReplyQuote("✅ Berhasil membeli " .. amount .. "g Emas seharga " .. format_rupiah(total_harga) .. ".\nSaldo: " .. format_rupiah(user.saldo))
    elseif action == "jual" then
        if user.emas < amount then return ctx:ReplyQuote("Emas kamu tidak cukup! Kamu punya " .. user.emas .. "g.") end
        user.emas = user.emas - amount
        user.saldo = user.saldo + total_harga
        ctx:React("💵")
        ctx:ReplyQuote("✅ Berhasil menjual " .. amount .. "g Emas dan mendapat " .. format_rupiah(total_harga) .. ".\nSaldo: " .. format_rupiah(user.saldo))
    end
    save_data(data)
end)

local function handle_leaderboard(ctx)
    local data = load_data()
    local market = update_market()
    local crypto = update_crypto()
    local list = {}

    for jid, user in pairs(data) do
        local total = (user.saldo or 0) + (user.bank or 0) + ((user.emas or 0) * 100000)
        -- Tambah value saham
        if type(user.portfolio) == "table" then
            for code, lembar in pairs(user.portfolio) do
                if lembar > 0 and market.companies[code] then
                    total = total + (lembar * market.companies[code].price)
                end
            end
        end
        -- Tambah value crypto
        if type(user.crypto_wallet) == "table" then
            for code, amount in pairs(user.crypto_wallet) do
                if amount > 0 and crypto.coins[code] then
                    total = total + (amount * crypto.coins[code].price)
                end
            end
        end
        table.insert(list, { name = user.name or jid, total = total })
    end
    table.sort(list, function(a, b) return a.total > b.total end)

    if #list == 0 then return ctx:ReplyQuote("Belum ada data.") end
    local medals = {"🥇", "🥈", "🥉", "4️⃣", "5️⃣"}
    local msg = "🏆 *Top 5 Sultan*\n_(Berdasarkan total kekayaan)_\n\n"
    for i = 1, math.min(5, #list) do
        msg = msg .. (medals[i] or (i .. ".")) .. " " .. list[i].name .. "\n   💎 " .. format_rupiah(list[i].total) .. "\n"
    end
    ctx:React("🏆")
    ctx:Reply(msg)
end

add_cmd("leaderboard", "💰 Ekonomi", "Lihat orang terkaya di bot", handle_leaderboard)
add_cmd("lb", "💰 Ekonomi", "Alias untuk leaderboard", handle_leaderboard)

-- ============================================================
-- COMMAND KLAIM
-- ============================================================
add_cmd("daily", "💰 Ekonomi", "Klaim saldo harian (24 Jam)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()
    local cooldown = 86400 -- 24 jam dalam detik

    if now - user.last_daily < cooldown then
        local sisa = cooldown - (now - user.last_daily)
        return ctx:ReplyQuote("⏳ Sabar boss! Kamu sudah klaim daily.\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    local reward = 10000
    user.saldo = user.saldo + reward
    user.last_daily = now
    save_data(data)

    ctx:React("🎁")
    ctx:ReplyQuote("🎁 *DAILY CLAIM*\nKamu mendapatkan " .. format_rupiah(reward) .. "!\nSaldo saat ini: " .. format_rupiah(user.saldo))
end)

add_cmd("wdaily", "💰 Ekonomi", "Klaim saldo mingguan (7 Hari)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()
    local cooldown = 604800 -- 7 hari

    if now - user.last_wdaily < cooldown then
        local sisa = cooldown - (now - user.last_wdaily)
        return ctx:ReplyQuote("⏳ Mingguan belum reset!\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    local reward = 50000
    user.saldo = user.saldo + reward
    user.last_wdaily = now
    save_data(data)

    ctx:React("🎊")
    ctx:ReplyQuote("🎊 *WEEKLY CLAIM*\nKamu mendapatkan " .. format_rupiah(reward) .. "!\nSaldo saat ini: " .. format_rupiah(user.saldo))
end)

add_cmd("mdaily", "💰 Ekonomi", "Klaim saldo bulanan (30 Hari)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()
    local cooldown = 2592000 -- 30 hari

    if now - user.last_mdaily < cooldown then
        local sisa = cooldown - (now - user.last_mdaily)
        return ctx:ReplyQuote("⏳ Bulanan belum reset!\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    local reward = 250000
    user.saldo = user.saldo + reward
    user.last_mdaily = now
    save_data(data)

    ctx:React("👑")
    ctx:ReplyQuote("👑 *MONTHLY CLAIM*\nKamu mendapatkan gajian bulanan " .. format_rupiah(reward) .. "!\nSaldo saat ini: " .. format_rupiah(user.saldo))
end)


-- ============================================================
-- COMMAND TRANSFER SALDO (FIXED)
-- ============================================================
local function handle_transfer(ctx)
    local target_raw, amountStr = ctx.Args:match("^(%S+)%s+(%d+)$")
    local amount = tonumber(amountStr)

    if not target_raw or not amount then
        return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "transfer <nomor_jid> <jumlah>\nContoh: " .. ctx.Prefix .. "transfer 62812xxxx 15000")
    end

    if amount < 100 then
        return ctx:ReplyQuote("❌ Minimal transfer adalah Rp100.")
    end

    -- Membersihkan nomor
    local clean_number = target_raw:gsub("%D", "")
    if clean_number == "" or #clean_number < 9 then
        return ctx:ReplyQuote("❌ Nomor target tidak valid!")
    end
    
    if clean_number:sub(1, 1) == "0" then
        clean_number = "62" .. clean_number:sub(2)
    end
    
    -- ⚠️ STRUKTUR TERPISAH (SEPERTI PERMINTAANMU)
    -- Target DM menggunakan JID standar agar pesan bisa terkirim
    local target_dm_jid = clean_number .. "@lid"
    
    -- Target DB menggunakan LID agar sinkron dengan ekonomi.json 
    -- (PERINGATAN: Ini akan menghasilkan LID palsu/Ghost Account)
    local target_db_lid = clean_number .. "@lid"

    if target_db_lid == ctx.Sender then
        return ctx:ReplyQuote("❌ Kamu tidak bisa mentransfer uang ke dirimu sendiri.")
    end

    local data = load_data()
    
    -- ctx.Sender di sini kemungkinan besar berisi LID asli si pengirim (misal: 136373...@lid)
    local sender_data = get_user(data, ctx.Sender, ctx.SenderName)

    if sender_data.saldo < amount then
        return ctx:ReplyQuote("❌ Saldo tidak cukup!\nSaldo kamu: " .. format_rupiah(sender_data.saldo))
    end

    -- Mengambil/membuat data penerima di JSON dengan LID palsu
    local receiver_data = get_user(data, target_db_lid, clean_number)

    -- Proses mutasi
    sender_data.saldo = sender_data.saldo - amount
    receiver_data.saldo = receiver_data.saldo + amount
    save_data(data)

    ctx:React("💸")
    ctx:ReplyQuote("✅ *TRANSFER BERHASIL*\n\nUang dikirim ke *" .. clean_number .. "*.\n_(Note: Saldo masuk ke " .. target_db_lid .. ")_")
end

add_cmd("transfer", "💰 Ekonomi", "Transfer uang ke pengguna lain", handle_transfer)
add_cmd("tf", "💰 Ekonomi", "Alias untuk fitur transfer", handle_transfer)

-- ============================================================
-- COMMAND COINFLIP (50/50 GAMBLE)
-- ============================================================
local function handle_coinflip(ctx)
    local bet = tonumber(ctx.Args)

    if not bet or bet < 0 then
        return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "coinflip <jumlah_taruhan>\nContoh:\n▸ " .. ctx.Prefix .. "coinflip 0 (Mode Gratis)\n▸ " .. ctx.Prefix .. "coinflip 20000 (Taruhan)")
    end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if bet > 0 and user.saldo < bet then
        return ctx:ReplyQuote("❌ Saldo tidak cukup!\nSaldo kamu: " .. format_rupiah(user.saldo))
    end

    local sides = {"Angka", "Gambar"}
    local koin_result = sides[math.random(1, 2)]
    local is_win = (math.random(1, 2) == 1)

    if bet == 0 then
        ctx:React(is_win and "🎉" or "💀")
        if is_win then
            return ctx:ReplyQuote("🪙 *COINFLIP (GRATISAN)*\n\nSisi koin: *" .. koin_result .. "*\n🎉 Kamu *MENANG*! Karena taruhan Rp0, tidak ada saldo yang bertambah.")
        else
            return ctx:ReplyQuote("🪙 *COINFLIP (GRATISAN)*\n\nSisi koin: *" .. koin_result .. "*\n💀 Kamu *KALAH*! Untung ini mode gratisan.")
        end
    end

    if is_win then
        local profit = math.floor(bet * 0.18)
        user.saldo = user.saldo + profit
        ctx:React("🎉")
        local msg = "🪙 *COINFLIP TARUHAN*\n\n"
        msg = msg .. "Sisi koin: *" .. koin_result .. "*\n"
        msg = msg .. "🎉 *KAMU MENANG!*\n\n"
        msg = msg .. "▸ Taruhan: " .. format_rupiah(bet) .. "\n"
        msg = msg .. "▸ Untung (18%): +" .. format_rupiah(profit) .. "\n"
        msg = msg .. "▸ Saldo Sekarang: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    else
        user.saldo = user.saldo - bet
        ctx:React("💀")
        local msg = "🪙 *COINFLIP TARUHAN*\n\n"
        msg = msg .. "Sisi koin: *" .. koin_result .. "*\n"
        msg = msg .. "💀 *KAMU KALAH!*\n\n"
        msg = msg .. "▸ Taruhan: " .. format_rupiah(bet) .. "\n"
        msg = msg .. "▸ Rugi: -" .. format_rupiah(bet) .. "\n"
        msg = msg .. "▸ Saldo Sekarang: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    end

    save_data(data)
end

add_cmd("coinflip", "💰 Ekonomi", "Lempar koin (0 = gratis, >0 = taruhan)", handle_coinflip)
add_cmd("cf", "💰 Ekonomi", "Alias untuk coinflip", handle_coinflip)

-- ============================================================
-- SLOT MACHINE
-- ============================================================
add_cmd("slot", "💰 Ekonomi", "Mesin slot 🎰 (.slot <jumlah>)", function(ctx)
    local bet = tonumber(ctx.Args)
    if not bet or bet < 500 then
        return ctx:ReplyQuote("🎰 *MESIN SLOT*\n\nCara pakai: " .. ctx.Prefix .. "slot <jumlah>\nMinimal taruhan: Rp500\nMaksimal: Rp1.000.000\n\n*Hadiah:*\n▸ 3x sama = Taruhan × 5\n▸ 2x sama = Taruhan × 2\n▸ 3x 💎 = JACKPOT! × 10")
    end
    if bet > 1000000 then return ctx:ReplyQuote("Maksimal taruhan Rp1.000.000") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    if user.saldo < bet then return ctx:ReplyQuote("Saldo tidak cukup!\nSaldo: " .. format_rupiah(user.saldo)) end

    local symbols = {"🍒", "🍋", "🔔", "⭐", "💎", "7️⃣", "🍇"}
    local s1 = symbols[math.random(#symbols)]
    local s2 = symbols[math.random(#symbols)]
    local s3 = symbols[math.random(#symbols)]

    local msg = "🎰 *MESIN SLOT*\n\n┌─────────┐\n│ " .. s1 .. " │ " .. s2 .. " │ " .. s3 .. " │\n└─────────┘\n\n"

    if s1 == "💎" and s2 == "💎" and s3 == "💎" then
        -- MEGA JACKPOT
        local winnings = bet * 10
        user.saldo = user.saldo + winnings - bet
        ctx:React("💎")
        msg = msg .. "💎💎💎 *MEGA JACKPOT!!!* 💎💎💎\nKamu menang " .. format_rupiah(winnings) .. "!!\nSaldo: " .. format_rupiah(user.saldo)
    elseif s1 == s2 and s2 == s3 then
        -- 3x match
        local winnings = bet * 5
        user.saldo = user.saldo + winnings - bet
        ctx:React("🎉")
        msg = msg .. "🎉 *TRIPLE MATCH!*\nKamu menang " .. format_rupiah(winnings) .. "!\nSaldo: " .. format_rupiah(user.saldo)
    elseif s1 == s2 or s2 == s3 or s1 == s3 then
        -- 2x match
        local winnings = bet * 2
        user.saldo = user.saldo + winnings - bet
        ctx:React("✨")
        msg = msg .. "✨ *DOUBLE MATCH!*\nKamu menang " .. format_rupiah(winnings) .. "!\nSaldo: " .. format_rupiah(user.saldo)
    else
        -- Kalah
        user.saldo = user.saldo - bet
        ctx:React("💀")
        msg = msg .. "💀 *Tidak cocok.* Rugi " .. format_rupiah(bet) .. "\nSaldo: " .. format_rupiah(user.saldo)
    end

    save_data(data)
    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- ROB COMMAND
-- ============================================================
add_cmd("rob", "💰 Ekonomi", "Rampok user lain (30% berhasil)", function(ctx)
    local target_raw = ctx.Args:match("^(%S+)")
    if not target_raw then
        return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "rob <nomor_wa>\nContoh: " .. ctx.Prefix .. "rob 62812xxxx\n\n⚠️ Jika gagal, kamu kena denda Rp5.000!\nCooldown: 30 menit")
    end

    local clean_number = target_raw:gsub("%D", "")
    local target = clean_number .. "@s.whatsapp.net"

    if target == ctx.Sender then
        return ctx:ReplyQuote("❌ Kamu tidak bisa merampok dirimu sendiri!")
    end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()

    -- Cooldown 30 menit
    if now - user.last_rob < 1800 then
        local sisa = 1800 - (now - user.last_rob)
        return ctx:ReplyQuote("⏳ Kamu masih kelelahan habis merampok!\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    -- Cek apakah target ada di database
    if not data[target] then
        return ctx:ReplyQuote("❌ Target tidak ditemukan di database!")
    end

    local victim = get_user(data, target, data[target].name or clean_number)

    -- [TAMBAHKAN KODE TAMENG DI SINI]
    if type(victim.inventory) == "table" and (victim.inventory["tameng"] or 0) > 0 then
        -- Korban punya tameng, hancurkan 1 tameng dan gagalkan pencurian!
        victim.inventory["tameng"] = victim.inventory["tameng"] - 1
        user.last_rob = now
        save_data(data)
        
        ctx:React("🛡️")
        return ctx:ReplyQuote("🛡️ *GAGAL MERAMPOK!*\n\nTarget dilindungi oleh *Tameng Anti-Rob*!\nTameng target hancur berantakan, tapi kamu gagal mencuri apapun.")
    end
    -- [BATAS PENAMBAHAN KODE TAMENG]

    -- Hanya bisa merampok saldo (bukan bank!)
    if victim.saldo < 100 then
        return ctx:ReplyQuote("❌ Target terlalu miskin untuk dirampok! (Saldo < Rp100)")
    end

    user.last_rob = now
    local chance = math.random(100)

    if chance <= 30 then
        -- Berhasil! Ambil 10-30% saldo korban
        local persen = math.random(10, 30)
        local stolen = math.floor(victim.saldo * persen / 100)
        if stolen < 100 then stolen = 100 end

        user.saldo = user.saldo + stolen
        victim.saldo = victim.saldo - stolen
        save_data(data)

        ctx:React("🦹")
        local msg = "🦹 *PERAMPOKAN BERHASIL!*\n\n"
        msg = msg .. "Kamu merampok *" .. (victim.name or clean_number) .. "* dan mendapat " .. format_rupiah(stolen) .. "!\n"
        msg = msg .. "Saldo kamu: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    else
        -- Gagal! Kena denda
        local denda = 5000
        user.saldo = user.saldo - denda
        if user.saldo < 0 then user.saldo = 0 end
        save_data(data)

        ctx:React("🚔")
        local msg = "🚔 *TERTANGKAP!*\n\n"
        msg = msg .. "Kamu gagal merampok *" .. (victim.name or clean_number) .. "*!\n"
        msg = msg .. "Kena denda: " .. format_rupiah(denda) .. "\n"
        msg = msg .. "Saldo kamu: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    end
end)

-- ============================================================
-- BANK SYSTEM
-- ============================================================
add_cmd("bank", "🏦 Bank", "Setor/Tarik uang ke bank (aman dari rob!)", function(ctx)
    local action, amountStr = ctx.Args:match("^(%a+)%s+(%d+)$")
    local amount = tonumber(amountStr)

    if not action or not amount then
        local msg = "🏦 *SISTEM BANK*\n\n"
        msg = msg .. "Uang di bank AMAN dari perampokan!\n"
        msg = msg .. "Bunga harian: *0.5%*\n\n"
        msg = msg .. "Cara pakai:\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "bank setor <jumlah>\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "bank tarik <jumlah>\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "bank bunga (klaim bunga)\n\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "bank setor 50000"
        return ctx:ReplyQuote(msg)
    end

    action = string.lower(action)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if action == "setor" then
        if user.saldo < amount then
            return ctx:ReplyQuote("❌ Saldo tidak cukup!\nSaldo: " .. format_rupiah(user.saldo))
        end
        if amount < 1000 then
            return ctx:ReplyQuote("❌ Minimal setor Rp1.000")
        end
        user.saldo = user.saldo - amount
        user.bank = user.bank + amount
        -- Set waktu untuk bunga jika baru pertama kali
        if user.last_bank_interest == 0 then
            user.last_bank_interest = os.time()
        end
        save_data(data)
        ctx:React("🏦")
        local msg = "🏦 *SETOR BERHASIL*\n\n"
        msg = msg .. "Disetor: " .. format_rupiah(amount) .. "\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo) .. "\n"
        msg = msg .. "Bank: " .. format_rupiah(user.bank)
        ctx:ReplyQuote(msg)
    elseif action == "tarik" then
        if user.bank < amount then
            return ctx:ReplyQuote("❌ Saldo bank tidak cukup!\nBank: " .. format_rupiah(user.bank))
        end
        user.bank = user.bank - amount
        user.saldo = user.saldo + amount
        save_data(data)
        ctx:React("💵")
        local msg = "🏦 *TARIK BERHASIL*\n\n"
        msg = msg .. "Ditarik: " .. format_rupiah(amount) .. "\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo) .. "\n"
        msg = msg .. "Bank: " .. format_rupiah(user.bank)
        ctx:ReplyQuote(msg)
    else
        ctx:ReplyQuote("❌ Perintah tidak valid. Gunakan: setor / tarik")
    end
end)

add_cmd("bunga", "🏦 Bank", "Klaim bunga bank harian (0.5%)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()

    if user.bank <= 0 then
        return ctx:ReplyQuote("❌ Kamu belum punya uang di bank! Gunakan " .. ctx.Prefix .. "bank setor <jumlah>")
    end

    if user.last_bank_interest == 0 then user.last_bank_interest = now end

    local elapsed = now - user.last_bank_interest
    if elapsed < 86400 then
        local sisa = 86400 - elapsed
        return ctx:ReplyQuote("⏳ Bunga belum bisa diklaim.\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    -- Hitung berapa hari (max 7 hari akumulasi)
    local days = math.floor(elapsed / 86400)
    if days > 7 then days = 7 end

    local interest_rate = 0.005 -- 0.5% per hari
    local total_interest = math.floor(user.bank * interest_rate * days)
    if total_interest < 1 then total_interest = 1 end

    user.bank = user.bank + total_interest
    user.last_bank_interest = now
    save_data(data)

    ctx:React("💰")
    local msg = "🏦 *BUNGA BANK*\n\n"
    msg = msg .. "Periode: " .. days .. " hari\n"
    msg = msg .. "Rate: 0.5%/hari\n"
    msg = msg .. "Bunga diterima: +" .. format_rupiah(total_interest) .. "\n\n"
    msg = msg .. "Saldo Bank: " .. format_rupiah(user.bank)
    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- 9. INVESTASI COMMANDS
-- ============================================================
-- ============================================================
-- 9. INVESTASI COMMANDS (PATCHED: Pagination)
-- ============================================================
add_cmd("peruinfo", "📈 Investasi", "Lihat info & harga saham (Bisa pakai halaman, misal: .peruinfo 2)", function(ctx)
    local market = update_market()
    local arg = string.upper(ctx.Args)
    
    -- Coba konversi argumen ke angka untuk mengecek apakah user meminta nomor halaman
    local page = tonumber(arg)

    ctx:React("📈")
    
    -- Jika argumen kosong ATAU argumen adalah angka (halaman)
    if arg == "" or page then
        page = page or 1
        
        -- Ekstrak semua data perusahaan ke dalam array agar bisa diurutkan dan dipotong
        local companies = {}
        for k, v in pairs(market.companies) do
            table.insert(companies, {code = k, name = v.name, price = v.price})
        end
        
        -- Urutkan berdasarkan harga tertinggi (opsional, agar konsisten)
        table.sort(companies, function(a, b) return a.price > b.price end)

        local items_per_page = 10
        local total_pages = math.ceil(#companies / items_per_page)
        
        if total_pages == 0 then
            return ctx:ReplyQuote("🏢 Belum ada perusahaan yang listing di bursa.")
        end

        -- Validasi input halaman agar tidak out-of-bounds
        if page < 1 then page = 1 end
        if page > total_pages then page = total_pages end

        -- Hitung index mulai dan akhir
        local start_idx = (page - 1) * items_per_page + 1
        local end_idx = math.min(page * items_per_page, #companies)

        local msg = "🏢 *Daftar Perusahaan Terbuka (Hal " .. page .. "/" .. total_pages .. ")*\n"
        msg = msg .. "_Harga berfluktuasi setiap ~10 detik_\n\n"
        
        for i = start_idx, end_idx do
            local c = companies[i]
            msg = msg .. "KODE: *" .. c.code .. "*\nNama: " .. c.name .. "\nHarga: " .. format_rupiah(c.price) .. "/lembar\n\n"
        end
        
        msg = msg .. "Gunakan *" .. ctx.Prefix .. "peruinfo <KODE>* untuk detail.\n"
        if page < total_pages then
            msg = msg .. "Gunakan *" .. ctx.Prefix .. "peruinfo " .. (page + 1) .. "* untuk halaman selanjutnya."
        end
        
        return ctx:ReplyQuote(msg)
    end

    -- Jika argumen BUKAN angka, asumsikan user mencari KODE SAHAM spesifik
    local comp = market.companies[arg]
    if not comp then 
        return ctx:ReplyQuote("❌ Perusahaan dengan kode *" .. arg .. "* tidak ditemukan, atau format halaman salah.") 
    end

    local risk = "🟢 Rendah"
    if comp.volatility >= 0.04 then risk = "🔴 Tinggi"
    elseif comp.volatility >= 0.015 then risk = "🟡 Sedang" end

    local trend_str = "📈 Naik"
    if comp.trend < 0 then trend_str = "📉 Turun"
    elseif comp.trend == 0 then trend_str = "➡️ Stabil" end

    local msg = "🏢 *Info Perusahaan*\n\n"
    msg = msg .. "Kode: *" .. arg .. "*\n"
    msg = msg .. "Nama: " .. comp.name .. "\n"
    msg = msg .. "Harga: *" .. format_rupiah(comp.price) .. "*\n"
    msg = msg .. "Risiko: " .. risk .. "\n"
    msg = msg .. "Tren: " .. trend_str .. "\n"
    msg = msg .. "Founder: " .. (comp.founder_name or "SYSTEM") .. "\n"
    msg = msg .. "Total Saham: " .. (comp.total_shares or "N/A") .. " lembar\n"
    msg = msg .. "Deskripsi: _" .. comp.desc .. "_"
    ctx:ReplyQuote(msg)
end)
add_cmd("invest", "📈 Investasi", "Beli/Jual saham (.invest beli KODE 10)", function(ctx)
    local action, code, amountStr = ctx.Args:match("^(%a+)%s+(%w+)%s+(%d+)$")
    if not action then return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "invest <beli/jual> <KODE> <lembar>\nContoh: " .. ctx.Prefix .. "invest beli MAKS 10") end
    
    action = string.lower(action)
    code = string.upper(code)
    local amount = tonumber(amountStr)

    local market = update_market()
    local comp = market.companies[code]
    if not comp then return ctx:ReplyQuote("Kode saham *" .. code .. "* tidak valid.") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local total_harga = amount * comp.price

    -- Load saham tracking
    local saham_data = load_saham()
    if not saham_data[code] then saham_data[code] = {} end

    if action == "beli" then
        if user.saldo < total_harga then return ctx:ReplyQuote("Saldo tidak cukup. Butuh " .. format_rupiah(total_harga)) end
        user.saldo = user.saldo - total_harga
        user.portfolio[code] = (user.portfolio[code] or 0) + amount

        -- Update saham.json tracking
        local tracker = saham_data[code][ctx.Sender] or { lembar = 0, total_invested = 0 }
        tracker.lembar = tracker.lembar + amount
        tracker.total_invested = tracker.total_invested + total_harga
        tracker.avg_price = math.floor(tracker.total_invested / tracker.lembar)
        tracker.name = ctx.SenderName
        saham_data[code][ctx.Sender] = tracker
        save_saham(saham_data)

        ctx:React("🤝")
        local msg = "✅ *BELI SAHAM BERHASIL*\n\n"
        msg = msg .. "Saham: *" .. code .. "* (" .. comp.name .. ")\n"
        msg = msg .. "Lembar: " .. amount .. "\n"
        msg = msg .. "Harga/lbr: " .. format_rupiah(comp.price) .. "\n"
        msg = msg .. "Total: " .. format_rupiah(total_harga) .. "\n"
        msg = msg .. "Avg Buy: " .. format_rupiah(tracker.avg_price) .. "/lbr\n\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    
    elseif action == "jual" then
        local user_shares = user.portfolio[code] or 0
        if user_shares < amount then return ctx:ReplyQuote("Saham kamu tidak cukup! Kamu hanya punya " .. user_shares .. " lembar.") end
        user.portfolio[code] = user.portfolio[code] - amount
        user.saldo = user.saldo + total_harga

        -- Update saham.json tracking
        local tracker = saham_data[code][ctx.Sender]
        if tracker then
            local profit = total_harga - (tracker.avg_price * amount)
            tracker.lembar = tracker.lembar - amount
            tracker.total_invested = tracker.total_invested - (tracker.avg_price * amount)
            if tracker.lembar <= 0 then
                saham_data[code][ctx.Sender] = nil
            else
                saham_data[code][ctx.Sender] = tracker
            end
            save_saham(saham_data)

            local profit_str = profit >= 0 and ("📈 +" .. format_rupiah(profit)) or ("📉 " .. format_rupiah(profit))
            ctx:React("💵")
            local msg = "✅ *JUAL SAHAM BERHASIL*\n\n"
            msg = msg .. "Saham: *" .. code .. "* (" .. comp.name .. ")\n"
            msg = msg .. "Lembar: " .. amount .. "\n"
            msg = msg .. "Harga/lbr: " .. format_rupiah(comp.price) .. "\n"
            msg = msg .. "Total: " .. format_rupiah(total_harga) .. "\n"
            msg = msg .. "P/L: " .. profit_str .. "\n\n"
            msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
            ctx:ReplyQuote(msg)
        else
            ctx:React("💵")
            ctx:ReplyQuote("✅ Berhasil menjual " .. amount .. " lembar saham *" .. code .. "* seharga " .. format_rupiah(total_harga) .. "\nSaldo: " .. format_rupiah(user.saldo))
        end
    else
        ctx:ReplyQuote("Tindakan tidak valid. Gunakan 'beli' atau 'jual'.")
    end
    save_data(data)
end)

-- ============================================================
-- IPO — INITIAL PUBLIC OFFERING (FIXED)
-- ============================================================
add_cmd("ipo", "📈 Investasi", "IPO saham baru (.ipo <KODE> <lembar> <hak_suara%>)", function(ctx)
    local code, lembarStr, hakStr = ctx.Args:match("^(%w+)%s+(%d+)%s+(%d+)$")
    
    if not code or not lembarStr or not hakStr then
        local msg = "🏛️ *IPO — Initial Public Offering*\n\n"
        msg = msg .. "Buat perusahaan baru dan listing di bursa!\n\n"
        msg = msg .. "Cara pakai: " .. ctx.Prefix .. "ipo <KODE> <lembar> <hak_suara%>\n\n"
        msg = msg .. "*Contoh:*\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "ipo NEON 1000 51\n"
        msg = msg .. "*Syarat:*\n"
        msg = msg .. "▸ Kode saham 2-5 huruf\n"
        msg = msg .. "▸ Minimal 10 lembar, maks 100.000\n"
        msg = msg .. "▸ Hak suara 1-100%"
        return ctx:ReplyQuote(msg)
    end

    code = string.upper(code)
    local lembar = tonumber(lembarStr)
    local hak_suara = tonumber(hakStr)

    if #code < 2 or #code > 5 then return ctx:ReplyQuote("❌ Kode saham harus 2-5 karakter!") end
    if not code:match("^%a+$") then return ctx:ReplyQuote("❌ Kode saham hanya boleh huruf!") end
    if lembar < 10 then return ctx:ReplyQuote("❌ Minimal 10 lembar saham!") end
    if lembar > 100000 then return ctx:ReplyQuote("❌ Maksimal 100.000 lembar saham!") end
    if hak_suara < 1 or hak_suara > 100 then return ctx:ReplyQuote("❌ Hak suara harus antara 1-100%!") end

    local market = update_market()
    if market.companies[code] then
        return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* sudah digunakan oleh *" .. market.companies[code].name .. "*!")
    end

    local harga_per_lembar = math.floor(100 / lembar * 100)
    
    -- [BUG FIX]: Mencegah eksploitasi harga di bawah batas "Lantai Bursa" (Rp50)
    if harga_per_lembar < 50 then 
        harga_per_lembar = 50 
    end
    
    local total_biaya = harga_per_lembar * lembar
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if user.saldo < total_biaya then
        local msg = "❌ Saldo tidak cukup untuk IPO!\n\n"
        msg = msg .. "Harga/lembar: " .. format_rupiah(harga_per_lembar) .. "\n"
        msg = msg .. "Total biaya: " .. format_rupiah(total_biaya) .. "\n"
        msg = msg .. "Saldo kamu: " .. format_rupiah(user.saldo)
        return ctx:ReplyQuote(msg)
    end

    user.saldo = user.saldo - total_biaya
    user.portfolio[code] = (user.portfolio[code] or 0) + lembar

    local volatility = 0.02
    if lembar >= 10000 then volatility = 0.008
    elseif lembar >= 5000 then volatility = 0.012
    elseif lembar >= 1000 then volatility = 0.015
    elseif lembar >= 100 then volatility = 0.025
    end

    market.companies[code] = {
        name = "PT " .. ctx.SenderName .. " Corp",
        price = harga_per_lembar,
        volatility = volatility,
        trend = 0.0005,
        desc = "IPO oleh " .. ctx.SenderName .. ". Hak suara founder: " .. hak_suara .. "%.",
        founder = ctx.Sender,
        founder_name = ctx.SenderName,
        founder_voting = hak_suara,
        total_shares = lembar,
        ipo_date = os.time()
    }

    local wf = io.open(MARKET_FILE, "w")
    if wf then wf:write(json.encode(market)); wf:close() end

    local saham_data = load_saham()
    if not saham_data[code] then saham_data[code] = {} end
    saham_data[code][ctx.Sender] = {
        lembar = lembar,
        total_invested = total_biaya,
        avg_price = harga_per_lembar,
        name = ctx.SenderName,
        is_founder = true
    }
    save_saham(saham_data)
    save_data(data)

    ctx:React("🏛️")
    local msg = "🏛️ *IPO BERHASIL!*\n\n"
    msg = msg .. "🎉 Selamat, perusahaan kamu sudah listing di bursa!\n\n"
    msg = msg .. "📋 *Detail IPO:*\n"
    msg = msg .. "▸ Kode: *" .. code .. "*\n"
    msg = msg .. "▸ Harga IPO: " .. format_rupiah(harga_per_lembar) .. "/lembar\n"
    msg = msg .. "▸ Total Lembar: " .. lembar .. "\n"
    msg = msg .. "▸ Total Biaya: " .. format_rupiah(total_biaya) .. "\n\n"
    msg = msg .. "💵 Sisa Saldo: " .. format_rupiah(user.saldo)
    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- MARKET OVERVIEW
-- ============================================================
add_cmd("market", "📈 Investasi", "Ringkasan pasar saham & market cap", function(ctx)
    local market = update_market()
    ctx:React("📊")

    local companies = {}
    for code, comp in pairs(market.companies) do
        local total_shares = comp.total_shares or 10000
        local market_cap = comp.price * total_shares
        table.insert(companies, {
            code = code,
            name = comp.name,
            price = comp.price,
            cap = market_cap,
            trend = comp.trend or 0
        })
    end

    table.sort(companies, function(a, b) return a.cap > b.cap end)

    local total_cap = 0
    for _, c in ipairs(companies) do total_cap = total_cap + c.cap end

    local msg = "📊 *MARKET OVERVIEW*\n"
    msg = msg .. "_Update: setiap ~10 detik_\n\n"
    msg = msg .. "💎 Total Kapitalisasi: *" .. format_rupiah(total_cap) .. "*\n"
    msg = msg .. "🏢 Perusahaan Listing: " .. #companies .. "\n\n"

    for i, c in ipairs(companies) do
        local trend_icon = c.trend >= 0 and "📈" or "📉"
        msg = msg .. i .. ". *" .. c.code .. "* — " .. c.name .. "\n"
        msg = msg .. "   💰 " .. format_rupiah(c.price) .. " | " .. trend_icon .. " Cap: " .. format_rupiah(c.cap) .. "\n"
    end

    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- PORTFOLIO (Detail + P/L)
-- ============================================================
add_cmd("portfolio", "📈 Investasi", "Detail portfolio saham + profit/loss", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local market = update_market()
    local saham_data = load_saham()

    ctx:React("📊")
    local msg = "📊 *PORTFOLIO " .. ctx.SenderName .. "*\n\n"

    local has_any = false
    local total_invested = 0
    local total_current = 0

    for code, lembar in pairs(user.portfolio) do
        if lembar > 0 and market.companies[code] then
            has_any = true
            local current_value = lembar * market.companies[code].price
            total_current = total_current + current_value

            local avg_price = 0
            local invested = 0
            if saham_data[code] and saham_data[code][ctx.Sender] then
                avg_price = saham_data[code][ctx.Sender].avg_price or 0
                invested = saham_data[code][ctx.Sender].total_invested or 0
            end
            total_invested = total_invested + invested

            local pl = current_value - invested
            local pl_pct = invested > 0 and string.format("%.1f", (pl / invested) * 100) or "0.0"
            local pl_icon = pl >= 0 and "📈" or "📉"
            local pl_str = pl >= 0 and ("+" .. format_rupiah(pl)) or ("-" .. format_rupiah(math.abs(pl)))

            msg = msg .. "*" .. code .. "* — " .. market.companies[code].name .. "\n"
            msg = msg .. "  Lembar: " .. lembar .. "\n"
            msg = msg .. "  Avg Buy: " .. format_rupiah(avg_price) .. "\n"
            msg = msg .. "  Harga Skrg: " .. format_rupiah(market.companies[code].price) .. "\n"
            msg = msg .. "  Nilai: " .. format_rupiah(current_value) .. "\n"
            msg = msg .. "  " .. pl_icon .. " P/L: " .. pl_str .. " (" .. pl_pct .. "%)\n\n"
        end
    end

    if not has_any then
        msg = msg .. "_Kamu belum punya saham apapun._\n"
        msg = msg .. "Gunakan " .. ctx.Prefix .. "invest beli <KODE> <lembar> untuk mulai investasi!"
    else
        local total_pl = total_current - total_invested
        local total_pct = total_invested > 0 and string.format("%.1f", (total_pl / total_invested) * 100) or "0.0"
        local total_icon = total_pl >= 0 and "📈" or "📉"

        msg = msg .. "━━━━━━━━━━━━━━━━━\n"
        msg = msg .. "💼 Total Invested: " .. format_rupiah(total_invested) .. "\n"
        msg = msg .. "💎 Nilai Saat Ini: " .. format_rupiah(total_current) .. "\n"
        msg = msg .. total_icon .. " *Total P/L: " .. (total_pl >= 0 and "+" or "") .. format_rupiah(total_pl) .. " (" .. total_pct .. "%)*"
    end

    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- DIVIDEN
-- ============================================================
add_cmd("dividen", "📈 Investasi", "Klaim dividen saham (24 jam)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()

    if now - user.last_dividen < 86400 then
        local sisa = 86400 - (now - user.last_dividen)
        return ctx:ReplyQuote("⏳ Dividen belum bisa diklaim.\nTunggu: *" .. format_time(sisa) .. "* lagi.")
    end

    local market = update_market()
    local total_dividen = 0
    local msg_detail = ""

    for code, lembar in pairs(user.portfolio) do
        if lembar > 0 and market.companies[code] then
            local comp = market.companies[code]
            -- Hanya perusahaan dengan harga >5000 yang kasih dividen
            if comp.price >= 5000 then
                -- Dividen 1-3% dari (harga × lembar)
                local rate = 0.01 + (math.random() * 0.02)
                local value = lembar * comp.price
                local div_amount = math.floor(value * rate)
                if div_amount > 0 then
                    total_dividen = total_dividen + div_amount
                    msg_detail = msg_detail .. "▸ " .. code .. ": " .. lembar .. " lbr × " .. string.format("%.1f%%", rate * 100) .. " = " .. format_rupiah(div_amount) .. "\n"
                end
            end
        end
    end

    if total_dividen == 0 then
        return ctx:ReplyQuote("❌ Kamu tidak punya saham yang memberikan dividen.\n\n_Syarat: Harga saham minimal Rp5.000/lembar._\nGunakan " .. ctx.Prefix .. "invest beli untuk membeli saham.")
    end

    user.saldo = user.saldo + total_dividen
    user.last_dividen = now
    save_data(data)

    ctx:React("💸")
    local msg = "💸 *DIVIDEN DITERIMA!*\n\n"
    msg = msg .. msg_detail .. "\n"
    msg = msg .. "💰 Total Dividen: *" .. format_rupiah(total_dividen) .. "*\n"
    msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- LEADERBOARD SAHAM
-- ============================================================
add_cmd("lbs", "📈 Investasi", "Leaderboard Pemegang Saham (.lbs KODE)", function(ctx)
    local code = string.upper(ctx.Args)
    if code == "" then return ctx:ReplyQuote("Masukkan kode saham. Contoh: " .. ctx.Prefix .. "lbs MAKS") end

    local market = update_market()
    if not market.companies[code] then return ctx:ReplyQuote("Kode saham tidak ditemukan.") end

    local data = load_data()
    local total_beredar = 0
    local list = {}

    for jid, user in pairs(data) do
        local shares = (user.portfolio and user.portfolio[code]) or 0
        if shares > 0 then
            total_beredar = total_beredar + shares
            table.insert(list, { name = user.name or jid, shares = shares })
        end
    end

    if #list == 0 then return ctx:ReplyQuote("Belum ada yang berinvestasi di " .. code .. ".") end

    table.sort(list, function(a, b) return a.shares > b.shares end)

    -- Cek info founder voting rights
    local comp = market.companies[code]
    local founder_info = ""
    if comp.founder_name then
        founder_info = "\n👑 Founder: " .. comp.founder_name .. " (Hak Suara: " .. (comp.founder_voting or 0) .. "%)\n"
    end

    ctx:React("📊")
    local msg = "📊 *Pemegang Saham " .. code .. "*\n" ..
                "Total Beredar: " .. total_beredar .. " lembar" ..
                founder_info .. "\n"
    
    local medals = {"🥇", "🥈", "🥉", "4️⃣", "5️⃣"}
    for i = 1, math.min(5, #list) do
        local persen = string.format("%.2f", (list[i].shares / total_beredar) * 100)
        msg = msg .. (medals[i] or (i .. ".")) .. " " .. list[i].name .. "\n   " .. list[i].shares .. " lembar (Kepemilikan: *" .. persen .. "%*)\n"
    end
    ctx:Reply(msg)
end)

-- ============================================================
-- 10. CRYPTO COMMANDS
-- ============================================================
add_cmd("crypto", "🪙 Crypto", "Lihat harga crypto saat ini", function(ctx)
    local crypto = update_crypto()
    local code = string.upper(ctx.Args)

    ctx:React("🪙")

    if code == "" then
        local coins = {}
        for k, v in pairs(crypto.coins) do
            table.insert(coins, {code = k, name = v.name, price = v.price, trend = v.trend or 0, volatility = v.volatility or 0})
        end
        table.sort(coins, function(a, b) return a.price > b.price end)

        local msg = "🪙 *CRYPTO MARKET*\n_Harga update setiap ~15 detik_\n_Volatilitas lebih tinggi dari saham!_\n\n"
        for _, coin in ipairs(coins) do
            local trend_icon = coin.trend >= 0 and "📈" or "📉"
            local risk = "🟢"
            if coin.volatility >= 0.06 then risk = "🔴"
            elseif coin.volatility >= 0.035 then risk = "🟡" end
            msg = msg .. trend_icon .. " *" .. coin.code .. "* — " .. coin.name .. "\n   💰 " .. format_rupiah(coin.price) .. " " .. risk .. "\n"
        end
        msg = msg .. "\nGunakan " .. ctx.Prefix .. "crypto <KODE> untuk detail.\n"
        msg = msg .. "Beli: " .. ctx.Prefix .. "buycrypto <KODE> <jumlah_rp>"
        return ctx:ReplyQuote(msg)
    end

    local coin = crypto.coins[code]
    if not coin then return ctx:ReplyQuote("Crypto *" .. code .. "* tidak ditemukan.") end

    local risk = "🟢 Rendah"
    if coin.volatility >= 0.06 then risk = "🔴 Sangat Tinggi"
    elseif coin.volatility >= 0.04 then risk = "🟡 Tinggi"
    elseif coin.volatility >= 0.025 then risk = "🟡 Sedang" end

    local trend_str = coin.trend >= 0 and "📈 Bullish" or "📉 Bearish"

    local msg = "🪙 *Info Crypto*\n\n"
    msg = msg .. "Kode: *" .. code .. "*\n"
    msg = msg .. "Nama: " .. coin.name .. "\n"
    msg = msg .. "Harga: *" .. format_rupiah(coin.price) .. "*\n"
    msg = msg .. "Risiko: " .. risk .. "\n"
    msg = msg .. "Tren: " .. trend_str .. "\n"
    msg = msg .. "Volatilitas: " .. string.format("%.1f%%", coin.volatility * 100)
    ctx:ReplyQuote(msg)
end)

add_cmd("buycrypto", "🪙 Crypto", "Beli crypto (.buycrypto BTC 100000)", function(ctx)
    local code, amountStr = ctx.Args:match("^(%w+)%s+(%d+)$")
    if not code or not amountStr then
        local msg = "Cara pakai: " .. ctx.Prefix .. "buycrypto <KODE> <jumlah_rupiah>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "buycrypto BTC 100000\n\n"
        msg = msg .. "_Kamu bisa membeli pecahan crypto!_"
        return ctx:ReplyQuote(msg)
    end

    code = string.upper(code)
    local spend = tonumber(amountStr)

    local crypto = update_crypto()
    local coin = crypto.coins[code]
    if not coin then return ctx:ReplyQuote("Crypto *" .. code .. "* tidak ditemukan.") end

    if spend < 1000 then return ctx:ReplyQuote("Minimal pembelian Rp1.000") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if user.saldo < spend then
        return ctx:ReplyQuote("Saldo tidak cukup!\nSaldo: " .. format_rupiah(user.saldo) .. "\nButuh: " .. format_rupiah(spend))
    end

    -- Hitung jumlah crypto yang didapat (bisa pecahan)
    local amount_crypto = spend / coin.price

    user.saldo = user.saldo - spend
    user.crypto_wallet[code] = (user.crypto_wallet[code] or 0) + amount_crypto
    save_data(data)

    ctx:React("🪙")
    local msg = "✅ *BELI CRYPTO BERHASIL*\n\n"
    msg = msg .. "🪙 Crypto: *" .. code .. "* (" .. coin.name .. ")\n"
    msg = msg .. "💰 Dibelanjakan: " .. format_rupiah(spend) .. "\n"
    msg = msg .. "📦 Didapat: " .. string.format("%.6f", amount_crypto) .. " " .. code .. "\n"
    msg = msg .. "📊 Harga saat beli: " .. format_rupiah(coin.price) .. "/" .. code .. "\n\n"
    msg = msg .. "💵 Sisa Saldo: " .. format_rupiah(user.saldo)
    ctx:ReplyQuote(msg)
end)

add_cmd("sellcrypto", "🪙 Crypto", "Jual crypto (.sellcrypto BTC 0.001)", function(ctx)
    local code, amountStr = ctx.Args:match("^(%w+)%s+([%d%.]+)$")
    if not code or not amountStr then
        local msg = "Cara pakai: " .. ctx.Prefix .. "sellcrypto <KODE> <jumlah>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "sellcrypto BTC 0.001\n"
        msg = msg .. "Gunakan 'all' untuk jual semua: " .. ctx.Prefix .. "sellcrypto BTC all"
        return ctx:ReplyQuote(msg)
    end

    code = string.upper(code)

    local crypto = update_crypto()
    local coin = crypto.coins[code]
    if not coin then return ctx:ReplyQuote("Crypto *" .. code .. "* tidak ditemukan.") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local owned = user.crypto_wallet[code] or 0

    if owned <= 0 then
        return ctx:ReplyQuote("❌ Kamu tidak punya " .. code .. "!")
    end

    local sell_amount
    if amountStr == "all" then
        sell_amount = owned
    else
        sell_amount = tonumber(amountStr)
        if not sell_amount or sell_amount <= 0 then
            return ctx:ReplyQuote("Jumlah tidak valid!")
        end
    end

    if sell_amount > owned then
        return ctx:ReplyQuote("❌ Kamu hanya punya " .. string.format("%.6f", owned) .. " " .. code)
    end

    local revenue = math.floor(sell_amount * coin.price)
    user.crypto_wallet[code] = owned - sell_amount
    if user.crypto_wallet[code] < 0.000001 then user.crypto_wallet[code] = 0 end
    user.saldo = user.saldo + revenue
    save_data(data)

    local msg = "✅ *JUAL CRYPTO BERHASIL*\n\n"
    msg = msg .. "🪙 Crypto: *" .. code .. "* (" .. coin.name .. ")\n"
    msg = msg .. "📦 Dijual: " .. string.format("%.6f", sell_amount) .. " " .. code .. "\n"
    msg = msg .. "💰 Diterima: " .. format_rupiah(revenue) .. "\n"
    msg = msg .. "📊 Harga saat jual: " .. format_rupiah(coin.price) .. "/" .. code .. "\n\n"
    msg = msg .. "💵 Saldo: " .. format_rupiah(user.saldo) .. "\n"
    msg = msg .. "🪙 Sisa " .. code .. ": " .. string.format("%.6f", user.crypto_wallet[code])

    ctx:React("💵")
    ctx:ReplyQuote(msg)
end)

add_cmd("cryptowallet", "🪙 Crypto", "Lihat isi wallet crypto + P/L", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local crypto = update_crypto()

    ctx:React("🪙")
    local msg = "🪙 *CRYPTO WALLET " .. ctx.SenderName .. "*\n\n"

    local has_any = false
    local total_value = 0

    -- Sorting crypto by value
    local wallet_list = {}
    for code, amount in pairs(user.crypto_wallet) do
        if amount > 0.000001 and crypto.coins[code] then
            has_any = true
            local value = amount * crypto.coins[code].price
            total_value = total_value + value
            table.insert(wallet_list, {
                code = code,
                name = crypto.coins[code].name,
                amount = amount,
                price = crypto.coins[code].price,
                value = value,
                trend = crypto.coins[code].trend or 0
            })
        end
    end

    if not has_any then
        msg = msg .. "_Wallet kosong._\n"
        msg = msg .. "Beli crypto: " .. ctx.Prefix .. "buycrypto <KODE> <jumlah_rp>"
        return ctx:ReplyQuote(msg)
    end

    table.sort(wallet_list, function(a, b) return a.value > b.value end)

    for _, w in ipairs(wallet_list) do
        local trend_icon = w.trend >= 0 and "📈" or "📉"
        msg = msg .. trend_icon .. " *" .. w.code .. "* — " .. w.name .. "\n"
        msg = msg .. "   Jumlah: " .. string.format("%.6f", w.amount) .. "\n"
        msg = msg .. "   Harga: " .. format_rupiah(w.price) .. "/" .. w.code .. "\n"
        msg = msg .. "   Nilai: " .. format_rupiah(w.value) .. "\n\n"
    end

    msg = msg .. "━━━━━━━━━━━━━━━━━\n"
    msg = msg .. "💎 *Total Nilai Crypto: " .. format_rupiah(total_value) .. "*"

    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- COMMAND LOTRE (MONEY SINK)
-- ============================================================
add_cmd("lotre", "💰 Ekonomi", "Beli tiket lotre (Harga: Rp25.000)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local harga_tiket = 25000

    if user.saldo < harga_tiket then
        return ctx:ReplyQuote("❌ Saldo tidak cukup untuk beli tiket lotre!\nHarga: " .. format_rupiah(harga_tiket))
    end

    -- Kurangi saldo langsung
    user.saldo = user.saldo - harga_tiket
    
    -- RNG (Random Number Generator) 1 - 1000
    local chance = math.random(1, 1000)

    if chance <= 5 then
        -- 0.5% Chance (Jackpot Sultan)
        local jackpot = 10000000
        user.saldo = user.saldo + jackpot
        save_data(data)
        ctx:React("🎰")
        local msg = "🎰 *MEGA JACKPOT!!!* 🎰\n\n"
        msg = msg .. "Gila! Tiketmu tembus hadiah utama!\n"
        msg = msg .. "Mendapatkan: " .. format_rupiah(jackpot) .. "\n"
        msg = msg .. "Saldo: " .. format_rupiah(user.saldo)
        ctx:ReplyQuote(msg)
    elseif chance <= 50 then
        -- 4.5% Chance (Menang Sedang)
        local win = 250000
        user.saldo = user.saldo + win
        save_data(data)
        ctx:React("🎉")
        ctx:ReplyQuote("🎉 *LUMAYAN!*\nKamu memenangkan " .. format_rupiah(win) .. " dari lotre!\nSaldo: " .. format_rupiah(user.saldo))
    else
        -- 95% Chance (Zonk / Kalah)
        save_data(data)
        ctx:React("💸")
        ctx:ReplyQuote("💸 *ZONK!*\nTiket nomor *" .. math.random(10000, 99999) .. "* tidak menang.\nSisa Saldo: " .. format_rupiah(user.saldo))
    end
end)

-- ============================================================
-- COMMAND ASET & PROPERTI
-- ============================================================
local DAFTAR_ASET = {
    { id = "motor", nama = "Motor Ojol", harga = 15000000, income = 50000, desc = "Pendapatan harian: Rp50.000" },
    { id = "kos", nama = "Kos-kosan 5 Pintu", harga = 100000000, income = 350000, desc = "Pendapatan harian: Rp350.000" },
    { id = "ruko", nama = "Ruko Strategis", harga = 500000000, income = 2000000, desc = "Pendapatan harian: Rp2.000.000" },
    { id = "pabrik", nama = "Pabrik Tekstil", harga = 2500000000, income = 12000000, desc = "Pendapatan harian: Rp12.000.000" },
    { id = "kasino", nama = "Kasino", harga = 1000000000000, income = 50500000000, desc = "Pendapatan harian: Rp50.000.000.000" }
}

add_cmd("aset", "💰 Ekonomi", "Beli & kelola properti (Passive Income)", function(ctx)
    local aksi = string.lower(ctx.Args)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    
    -- Inisialisasi data aset untuk user lama yang belum punya
    if type(user.aset) ~= "table" then user.aset = {} end
    if not user.last_aset_claim then user.last_aset_claim = 0 end

    -- 1. Tampilkan List Aset & Kepemilikan (Jika tanpa argumen)
    if aksi == "" then
        ctx:React("🏢")
        local msg = "🏢 *PASAR PROPERTI & ASET*\n\n"
        msg = msg .. "Gunakan: " .. ctx.Prefix .. "aset beli <id_aset>\nGunakan: " .. ctx.Prefix .. "aset klaim (Klaim hasil harian)\n\n"
        msg = msg .. "🛒 *Daftar Aset Tersedia:*\n"
        for _, v in ipairs(DAFTAR_ASET) do
            local punya = user.aset[v.id] or 0
            msg = msg .. "▸ *" .. v.id .. "* — " .. v.nama .. "\n"
            msg = msg .. "  Harga: " .. format_rupiah(v.harga) .. " | " .. v.desc .. "\n"
            msg = msg .. "  Dimiliki: *" .. punya .. "* unit\n\n"
        end
        return ctx:ReplyQuote(msg)
    end

    -- 2. Logika Klaim Penghasilan Harian
    if aksi == "klaim" then
        local now = os.time()

        -- [TAMBAHKAN KODE BLOCKER PBB DI SINI]
        if not user.last_pbb then user.last_pbb = 0 end
        if now - user.last_pbb >= 604800 then -- Jika nunggak lebih dari 7 hari
            ctx:React("🔒")
            return ctx:ReplyQuote("🔒 *ASET DIBEKUKAN!*\n\nKamu menunggak Pajak Bumi dan Bangunan (PBB)!\nSilakan lunasi tagihanmu terlebih dahulu dengan mengetik: *" .. ctx.Prefix .. "pbb bayar*")
        end
        -- [BATAS AKHIR PENAMBAHAN]

        if now - user.last_aset_claim < 86400 then
            local sisa = 86400 - (now - user.last_aset_claim)
            return ctx:ReplyQuote("⏳ Asetmu masih diproses/disewa orang!\nTunggu: *" .. format_time(sisa) .. "* lagi.")
        end

        local total_income = 0
        local detail = ""
        for _, v in ipairs(DAFTAR_ASET) do
            local jumlah = user.aset[v.id] or 0
            if jumlah > 0 then
                local income_tipe = jumlah * v.income
                total_income = total_income + income_tipe
                detail = detail .. "▸ " .. v.nama .. " (" .. jumlah .. "x): " .. format_rupiah(income_tipe) .. "\n"
            end
        end

        if total_income == 0 then
            return ctx:ReplyQuote("❌ Kamu belum punya aset sama sekali! Beli dulu pakai " .. ctx.Prefix .. "aset beli <id_aset>")
        end

        user.saldo = user.saldo + total_income
        user.last_aset_claim = now
        save_data(data)

        ctx:React("💸")
        local msg = "💸 *KLAIM PASSIVE INCOME*\n\n"
        msg = msg .. detail .. "\n"
        msg = msg .. "💰 Total Pendapatan: *" .. format_rupiah(total_income) .. "*\n"
        msg = msg .. "💵 Saldo Sekarang: " .. format_rupiah(user.saldo)
        return ctx:ReplyQuote(msg)
    end

    -- 3. Logika Beli Aset
    if string.match(aksi, "^beli%s+(%w+)$") then
        local id_target = string.match(aksi, "^beli%s+(%w+)$")
        local aset_terpilih = nil

        for _, v in ipairs(DAFTAR_ASET) do
            if v.id == id_target then aset_terpilih = v; break end
        end

        if not aset_terpilih then return ctx:ReplyQuote("❌ ID Aset tidak ditemukan! Ketik " .. ctx.Prefix .. "aset untuk melihat daftar.") end

        if user.saldo < aset_terpilih.harga then
            return ctx:ReplyQuote("❌ Saldo tidak cukup!\nHarga " .. aset_terpilih.nama .. ": " .. format_rupiah(aset_terpilih.harga) .. "\nSaldo: " .. format_rupiah(user.saldo))
        end

        user.saldo = user.saldo - aset_terpilih.harga
        user.aset[aset_terpilih.id] = (user.aset[aset_terpilih.id] or 0) + 1
        save_data(data)

        ctx:React("🤝")
        local msg = "🤝 *PEMBELIAN SUKSES*\n\n"
        msg = msg .. "Selamat! Kamu baru saja membeli properti *" .. aset_terpilih.nama .. "* seharga " .. format_rupiah(aset_terpilih.harga) .. ".\n"
        msg = msg .. "Kamu sekarang punya " .. user.aset[aset_terpilih.id] .. " unit properti ini.\n\n"
        msg = msg .. "Sisa Saldo: " .. format_rupiah(user.saldo) .. "\n"
        msg = msg .. "_Jangan lupa klaim hasilnya besok dengan " .. ctx.Prefix .. "aset klaim_"
        return ctx:ReplyQuote(msg)
    end

    -- Jika argumen salah
    ctx:ReplyQuote("❌ Format salah! Gunakan:\n▸ " .. ctx.Prefix .. "aset\n▸ " .. ctx.Prefix .. "aset beli <id_aset>\n▸ " .. ctx.Prefix .. "aset klaim")
end)

-- ============================================================
-- COMMAND PBB (PAJAK BUMI DAN BANGUNAN)
-- ============================================================
add_cmd("pbb", "💰 Ekonomi", "Cek & Bayar Pajak Properti (Wajib 7 Hari)", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local aksi = string.lower(ctx.Args)
    local now = os.time()
    
    -- Inisialisasi data pajak
    if not user.last_pbb then user.last_pbb = 0 end
    
    -- Definisi harga aset untuk hitung pajak (harus sama dengan DAFTAR_ASET)
    local HARGA_ASET = {
        motor = 15000000,
        kos = 100000000,
        ruko = 500000000,
        pabrik = 2500000000,
        kasino = 35500000000
    }

    -- Hitung total nilai kekayaan properti
    local total_value = 0
    if type(user.aset) == "table" then
        for id, jumlah in pairs(user.aset) do
            if HARGA_ASET[id] then
                total_value = total_value + (jumlah * HARGA_ASET[id])
            end
        end
    end

    if total_value == 0 then
        return ctx:ReplyQuote("📝 Kamu tidak memiliki aset properti apapun, jadi kamu dibebaskan dari pajak PBB!")
    end

    -- Pajak ditetapkan 5% dari total nilai aset
    local pajak = math.floor(total_value * 0.05)
    local tenggat_waktu = 604800 -- 7 Hari dalam detik

    if aksi == "bayar" then
        -- Cek apakah sudah bayar dan belum jatuh tempo
        if now - user.last_pbb < tenggat_waktu and user.last_pbb ~= 0 then
            local sisa = tenggat_waktu - (now - user.last_pbb)
            return ctx:ReplyQuote("✅ Pajak PBB kamu sudah lunas!\nJatuh tempo berikutnya dalam: *" .. format_time(sisa) .. "*") 
        end

        -- Cek saldo untuk bayar pajak
        if user.saldo < pajak then
            ctx:React("❌") 
            return ctx:ReplyQuote("❌ Saldo tidak cukup untuk membayar pajak!\nTagihan PBB: " .. format_rupiah(pajak) .. "\nSaldo: " .. format_rupiah(user.saldo)) 
        end

        -- Proses potong saldo
        user.saldo = user.saldo - pajak
        user.last_pbb = now
        save_data(data)

        ctx:React("🏛️") 
        local msg = "🏛️ *PEMBAYARAN PBB BERHASIL*\n\n"
        msg = msg .. "Terima kasih telah menjadi warga negara yang taat pajak!\nAset kamu sekarang aman dari pembekuan.\n\n"
        msg = msg .. "Total Dibayar: *" .. format_rupiah(pajak) .. "*\n"
        msg = msg .. "Sisa Saldo: " .. format_rupiah(user.saldo)
        return ctx:ReplyQuote(msg) 
    else
        -- Jika argumen kosong, tampilkan Info Tagihan
        local status = (now - user.last_pbb >= tenggat_waktu) and "🔴 NUNGGAK" or "🟢 LUNAS"
        if user.last_pbb == 0 then status = "🔴 NUNGGAK (Belum Pernah Bayar)" end

        ctx:React("📋") 
        local msg = "🏛️ *INFO PAJAK PBB*\n\n"
        msg = msg .. "Total Nilai Aset: " .. format_rupiah(total_value) .. "\n"
        msg = msg .. "Tagihan Pajak (5%): *" .. format_rupiah(pajak) .. "*\n"
        msg = msg .. "Status: " .. status .. "\n\n"
        msg = msg .. "_Gunakan " .. ctx.Prefix .. "pbb bayar untuk melunasi._\n" 
        msg = msg .. "⚠️ *Peringatan:* Jika status NUNGGAK, kamu tidak bisa klaim hasil aset harian!"
        return ctx:ReplyQuote(msg) 
    end
end)

-- ============================================================
-- COMMAND SHOP & INVENTORY
-- ============================================================
local DAFTAR_ITEM = {
    { id = "tameng", nama = "Tameng Anti-Rob", harga = 150000, desc = "Melindungi saldo dari 1x perampokan (Pasif)." },
    { id = "kopi", nama = "Kopi Espresso", harga = 20000, desc = "Mereset cooldown fitur kerja (Aktif)." }
}

add_cmd("shop", "💰 Ekonomi", "Beli item pendukung (Tameng/Kopi)", function(ctx)
    local aksi, target = ctx.Args:match("^(%a+)%s+(%w+)$")
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    if type(user.inventory) ~= "table" then user.inventory = {} end

    -- Tampilkan daftar item
    if not aksi or not target then
        ctx:React("🛒")
        local msg = "🛒 *BLACK MARKET / SHOP*\n\n"
        msg = msg .. "Gunakan: " .. ctx.Prefix .. "shop beli <id_item>\n\n"
        for _, item in ipairs(DAFTAR_ITEM) do
            msg = msg .. "▸ *" .. item.id .. "* — " .. item.nama .. "\n"
            msg = msg .. "  Harga: " .. format_rupiah(item.harga) .. "\n"
            msg = msg .. "  Efek: " .. item.desc .. "\n\n"
        end
        return ctx:ReplyQuote(msg)
    end

    -- Beli item
    if aksi == "beli" then
        local selected_item = nil
        for _, item in ipairs(DAFTAR_ITEM) do
            if item.id == target then selected_item = item; break end
        end

        if not selected_item then return ctx:ReplyQuote("❌ Item tidak ditemukan!") end
        if user.saldo < selected_item.harga then 
            return ctx:ReplyQuote("❌ Saldo tidak cukup!\nHarga: " .. format_rupiah(selected_item.harga)) 
        end

        user.saldo = user.saldo - selected_item.harga
        user.inventory[target] = (user.inventory[target] or 0) + 1
        save_data(data)

        ctx:React("🛍️")
        return ctx:ReplyQuote("🛍️ *PEMBELIAN BERHASIL*\nKamu membeli *" .. selected_item.nama .. "*. \nCek tasmu dengan *" .. ctx.Prefix .. "inv*.\nSisa saldo: " .. format_rupiah(user.saldo))
    end
end)

add_cmd("inv", "💰 Ekonomi", "Lihat isi tas/inventory", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    if type(user.inventory) ~= "table" then user.inventory = {} end

    local msg = "🎒 *INVENTORY KAMU*\n\n"
    local ada = false
    for id, jumlah in pairs(user.inventory) do
        if jumlah > 0 then
            ada = true
            msg = msg .. "▸ *" .. id .. "* : " .. jumlah .. " buah\n"
        end
    end

    if not ada then msg = msg .. "_Tasmu kosong. Beli item di " .. ctx.Prefix .. "shop_" end
    ctx:React("🎒")
    ctx:ReplyQuote(msg)
end)

add_cmd("use", "💰 Ekonomi", "Gunakan item dari inventory", function(ctx)
    local id_item = string.lower(ctx.Args)
    if id_item == "" then return ctx:ReplyQuote("Cara pakai: " .. ctx.Prefix .. "use <id_item>") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    if type(user.inventory) ~= "table" then user.inventory = {} end

    if (user.inventory[id_item] or 0) <= 0 then
        return ctx:ReplyQuote("❌ Kamu tidak punya item *" .. id_item .. "* di inventory!")
    end

    if id_item == "kopi" then
        user.inventory["kopi"] = user.inventory["kopi"] - 1
        user.last_kerja = 0 -- Reset cooldown kerja
        save_data(data)
        ctx:React("☕")
        return ctx:ReplyQuote("☕ *Slurpp!* Kamu meminum Kopi Espresso.\nEnergi kembali penuh! Cooldown *" .. ctx.Prefix .. "kerja* telah direset.")
    elseif id_item == "tameng" then
        return ctx:ReplyQuote("🛡️ *Tameng Anti-Rob* adalah item pasif.\nSelama ada di inventory, kamu akan otomatis terlindungi dari perampokan.")
    else
        return ctx:ReplyQuote("❌ Item ini tidak bisa digunakan secara manual.")
    end
end)

-- ============================================================
-- COMMAND TRANSFER SAHAM (.tfsaham)
-- ============================================================
add_cmd("tfsaham", "📈 Investasi", "Transfer saham ke pemain lain", function(ctx)
    local code, target_raw, amountStr = ctx.Args:match("^(%w+)%s+(%S+)%s+(%d+)$")
    local amount = tonumber(amountStr)

    if not code or not target_raw or not amount then
        local msg = "📈 *TRANSFER SAHAM*\n\n"
        msg = msg .. "Cara pakai: " .. ctx.Prefix .. "tfsaham <KODE> <JID> <Lembar>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "tfsaham MAKS xxxxxx@lid 50"
        return ctx:ReplyQuote(msg)
    end

    code = string.upper(code)
    if amount < 1 then return ctx:ReplyQuote("❌ Minimal transfer 1 lembar saham.") end

    -- Membersihkan nomor target
    local clean_number = target_raw:gsub("%D", "")
    if clean_number == "" or #clean_number < 9 then
        return ctx:ReplyQuote("❌ Nomor target tidak valid!")
    end
    if clean_number:sub(1, 1) == "0" then clean_number = "62" .. clean_number:sub(2) end
    
    local target_jid = clean_number .. "@lid"
    if target_jid == ctx.Sender then
        return ctx:ReplyQuote("❌ Kamu tidak bisa transfer saham ke dirimu sendiri.")
    end

    local market = update_market()
    local comp = market.companies[code]
    if not comp then return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* tidak valid/tidak ditemukan.") end

    local data = load_data()
    local sender_data = get_user(data, ctx.Sender, ctx.SenderName)
    
    local sender_shares = sender_data.portfolio[code] or 0
    if sender_shares < amount then
        return ctx:ReplyQuote("❌ Saham tidak cukup! Kamu hanya punya " .. sender_shares .. " lembar *" .. code .. "*.")
    end

    local receiver_data = get_user(data, target_jid, clean_number)

    -- Load saham tracker untuk hitung Average Price & Invested Value
    local saham_data = load_saham()
    if not saham_data[code] then saham_data[code] = {} end
    
    -- Ambil tracker, fallback jika tidak ada
    local sender_tracker = saham_data[code][ctx.Sender] or { lembar = sender_shares, total_invested = sender_shares * comp.price, avg_price = comp.price }
    local receiver_tracker = saham_data[code][target_jid] or { lembar = 0, total_invested = 0, avg_price = 0, name = clean_number }

    -- 1. Pindah Kepemilikan (ekonomi.json)
    sender_data.portfolio[code] = sender_data.portfolio[code] - amount
    receiver_data.portfolio[code] = (receiver_data.portfolio[code] or 0) + amount

    -- 2. Kalkulasi Average Price (saham.json)
    -- Saham yang ditransfer masuk sebagai 'fresh equity' berdasarkan harga pasar saat ini
    local transfer_value = amount * comp.price 

    -- Update Receiver Tracker
    receiver_tracker.lembar = receiver_tracker.lembar + amount
    receiver_tracker.total_invested = receiver_tracker.total_invested + transfer_value
    receiver_tracker.avg_price = math.floor(receiver_tracker.total_invested / receiver_tracker.lembar)
    
    -- Update Sender Tracker
    sender_tracker.lembar = sender_tracker.lembar - amount
    sender_tracker.total_invested = sender_tracker.total_invested - (sender_tracker.avg_price * amount)
    
    -- Cleanup jika saham pengirim habis
    if sender_tracker.lembar <= 0 then
        saham_data[code][ctx.Sender] = nil
    else
        saham_data[code][ctx.Sender] = sender_tracker
    end
    saham_data[code][target_jid] = receiver_tracker

    -- 3. Simpan Perubahan
    save_saham(saham_data)
    save_data(data)

    ctx:React("🤝")
    local msg = "🤝 *TRANSFER SAHAM BERHASIL*\n\n"
    msg = msg .. "Kirim ke: *" .. clean_number .. "*\n"
    msg = msg .. "Saham: *" .. code .. "* (" .. comp.name .. ")\n"
    msg = msg .. "Jumlah: " .. amount .. " lembar\n"
    msg = msg .. "Sisa sahammu: " .. (sender_data.portfolio[code] or 0) .. " lembar"
    ctx:ReplyQuote(msg)
end)

-- ============================================================
-- COMMAND TANAH & PERTANIAN (Sistem Aset Dinamis)
-- ============================================================
local HARGA_TANAH = 5000000 -- Harga Rp 5.000.000 per Hektar

local function handle_tanah(ctx)
    -- Membaca argumen (misal: "beli 2", "jual 1", atau "panen")
    local aksi, amountStr = ctx.Args:match("^(%a+)%s*(%d*)$")
    local jumlah = tonumber(amountStr) or 1
    
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    
    -- Inisialisasi properti tanah pada user jika belum ada
    if type(user.tanah) ~= "number" then user.tanah = 0 end
    if type(user.last_panen) ~= "number" then user.last_panen = 0 end

    -- Jika argumen kosong, tampilkan dashboard tanah
    if not aksi then
        ctx:React("🌾")
        local msg = "🌾 *MANAJEMEN ASET TANAH*\n\n"
        msg = msg .. "Harga per Hektar: *" .. format_rupiah(HARGA_TANAH) .. "*\n\n"
        msg = msg .. "Cara pakai:\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "tanah beli <jumlah>\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "tanah jual <jumlah>\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "tanah panen (Mulai bertani!)\n\n"
        msg = msg .. "Lahan Dimiliki: *" .. user.tanah .. " Hektar*"
        return ctx:ReplyQuote(msg)
    end

    aksi = string.lower(aksi)

    -- Logika: Beli Tanah
    if aksi == "beli" then
        if jumlah < 1 then return ctx:ReplyQuote("❌ Jumlah minimal pembelian adalah 1 Hektar.") end
        local total_harga = jumlah * HARGA_TANAH
        if user.saldo < total_harga then
            return ctx:ReplyQuote("❌ Saldo tidak cukup!\nButuh: " .. format_rupiah(total_harga) .. "\nSaldo: " .. format_rupiah(user.saldo))
        end
        
        user.saldo = user.saldo - total_harga
        user.tanah = user.tanah + jumlah
        save_data(data)
        
        ctx:React("🤝")
        return ctx:ReplyQuote("✅ *BERHASIL MEMBELI TANAH*\nKamu membeli " .. jumlah .. " Hektar lahan seharga " .. format_rupiah(total_harga) .. ".\nTotal Lahan: *" .. user.tanah .. " Hektar*")

    -- Logika: Jual Tanah (Kena pajak depresiasi 20%)
    elseif aksi == "jual" then
        if jumlah < 1 then return ctx:ReplyQuote("❌ Jumlah minimal penjualan adalah 1 Hektar.") end
        if user.tanah < jumlah then
            return ctx:ReplyQuote("❌ Tanahmu tidak cukup! Kamu hanya punya " .. user.tanah .. " Hektar.")
        end
        
        local harga_jual = HARGA_TANAH * 0.8 -- Depresiasi 20%
        local total_dapat = jumlah * harga_jual
        
        user.tanah = user.tanah - jumlah
        user.saldo = user.saldo + total_dapat
        save_data(data)
        
        ctx:React("💵")
        return ctx:ReplyQuote("✅ *BERHASIL MENJUAL TANAH*\nKamu menjual " .. jumlah .. " Hektar lahan dan mendapatkan " .. format_rupiah(total_dapat) .. " (Pajak/Depresiasi 20%).\nTotal Lahan: *" .. user.tanah .. " Hektar*")

    -- Logika: Event Panen Dinamis
    elseif aksi == "panen" then
        if user.tanah < 1 then
            return ctx:ReplyQuote("❌ Kamu belum punya lahan! Beli dulu dengan *" .. ctx.Prefix .. "tanah beli*")
        end

        local now = os.time()
        local cooldown = 14400 -- Cooldown 4 Jam

        if now - user.last_panen < cooldown then
            local sisa = cooldown - (now - user.last_panen)
            return ctx:ReplyQuote("⏳ Tanamanmu belum siap panen!\nTunggu: *" .. format_time(sisa) .. "* lagi.")
        end

        user.last_panen = now
        local chance = math.random(1, 100)
        local msg = "🚜 *HASIL PANEN*\nLahan: " .. user.tanah .. " Hektar\n\n"

        -- RNG Events (Gacha Panen)
        if chance <= 15 then
            -- 15% Chance: Hama (Gagal Panen)
            save_data(data)
            ctx:React("🐛")
            msg = msg .. "🐛 *Gagal Panen!* Lahanmu diserang hama belalang wereng. Kamu tidak mendapatkan hasil apa-apa kali ini."
            return ctx:ReplyQuote(msg)
        elseif chance <= 65 then
            -- 50% Chance: Panen Normal (Rp 150.000 / hektar)
            local hasil = user.tanah * 150000
            user.saldo = user.saldo + hasil
            save_data(data)
            ctx:React("🌾")
            msg = msg .. "🌾 *Panen Normal.* Musim ini berjalan lancar. Kamu meraup keuntungan sebesar *" .. format_rupiah(hasil) .. "*!"
            return ctx:ReplyQuote(msg)
        elseif chance <= 95 then
            -- 30% Chance: Panen Raya (Rp 350.000 / hektar)
            local hasil = user.tanah * 350000
            user.saldo = user.saldo + hasil
            save_data(data)
            ctx:React("🌟")
            msg = msg .. "🌟 *PANEN RAYA!* Cuaca sangat mendukung, hasil bumimu melimpah ruah! Kamu mendapatkan *" .. format_rupiah(hasil) .. "*!"
            return ctx:ReplyQuote(msg)
        else
            -- 5% Chance: Harta Karun (Rp 150.000 / hektar + Jackpot Rp 5.000.000 fix)
            local hasil = (user.tanah * 150000) + 5000000
            user.saldo = user.saldo + hasil
            save_data(data)
            ctx:React("💎")
            msg = msg .. "💎 *JACKPOT HARTA KARUN!* Saat membajak sawah, traktor milikmu menabrak peti berisi emas peninggalan zaman kolonial!\n\nTotal Keuntungan: *" .. format_rupiah(hasil) .. "*!"
            return ctx:ReplyQuote(msg)
        end
    else
        ctx:React("❓")
        return ctx:ReplyQuote("❌ Perintah tidak valid. Gunakan: beli / jual / panen")
    end
end

-- ============================================================
-- REGISTRASI COMMAND & ALIAS
-- ============================================================
add_cmd("tanah", "💰 Ekonomi", "Beli lahan dan panen hasil bumimu", handle_tanah)
add_cmd("land", "💰 Ekonomi", "Alias untuk fitur tanah", handle_tanah)
add_cmd("plot", "💰 Ekonomi", "Alias untuk fitur tanah", handle_tanah)


local function handle_addsaham(ctx)
    -- Guard: Hanya Owner yang bisa akses
    if ctx.Sender ~= OWNER_JID then
        ctx:React("🚫") -- Reaksi penolakan senyap
        return
    end

    local args = ctx.Args

    -- Parser 1 (Advanced): Mendukung kustomisasi Volatilitas & Trend
    -- Format: KODE Harga Lembar Volatilitas Trend Nama Perusahaan
    local code, priceStr, sharesStr, volStr, trendStr, name = args:match("^(%w+)%s+(%d+)%s+(%d+)%s+([%d%.]+)%s+([%-%d%.]+)%s+(.+)$")
    
    -- Parser 2 (Simple): Auto-kalkulasi Volatilitas & Trend
    -- Format: KODE Harga Lembar Nama Perusahaan
    if not code then
        code, priceStr, sharesStr, name = args:match("^(%w+)%s+(%d+)%s+(%d+)%s+(.+)$")
        volStr = nil
        trendStr = nil
    end

    if not code then
        local msg = "🛠️ *ADMIN PANEL: Add Saham*\n\n"
        msg = msg .. "*Format 1 (Simple):*\n▸ " .. ctx.Prefix .. "addsaham <KODE> <Harga> <Lembar> <Nama>\n"
        msg = msg .. "*Format 2 (Advanced):*\n▸ " .. ctx.Prefix .. "addsaham <KODE> <Harga> <Lembar> <Vol> <Trend> <Nama>\n\n"
        msg = msg .. "*Contoh Advanced:*\n▸ " .. ctx.Prefix .. "addsaham GOTO 50 10000 0.05 -0.002 PT GoTo"
        return ctx:ReplyQuote(msg)
    end

    code = string.upper(code)
    local price = tonumber(priceStr)
    local shares = tonumber(sharesStr)

    if #code < 2 or #code > 5 then return ctx:ReplyQuote("❌ Kode saham harus 2-5 karakter!") end
    if price < 1 then return ctx:ReplyQuote("❌ Harga minimal saham adalah Rp1!") end

    -- Load Market Data
    local market = update_market()
    if market.companies[code] then
        return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* sudah terdaftar di bursa!")
    end

    -- Hitung Volatilitas & Trend (Custom vs Auto)
    local volatility = 0.02
    if volStr then 
        volatility = tonumber(volStr)
    else
        -- Auto-kalkulasi jika argumen tidak diberikan
        if shares >= 10000 then volatility = 0.008
        elseif shares >= 5000 then volatility = 0.012
        elseif shares >= 1000 then volatility = 0.015
        elseif shares >= 100 then volatility = 0.025 end
    end

    local trend = 0.0005
    if trendStr then trend = tonumber(trendStr) end

    -- Inject Saham Baru (Founder = SYSTEM)
    market.companies[code] = {
        name = name,
        price = price,
        volatility = volatility,
        trend = trend,
        desc = "Saham eksklusif yang dilisting resmi oleh SYSTEM.",
        founder = "SYSTEM",
        founder_name = "SYSTEM",
        total_shares = shares,
        ipo_date = os.time()
    }

    -- Simpan Market Data
    local wf = io.open("inves.json", "w")
    if wf then 
        wf:write(json.encode(market))
        wf:close() 
    else
        return ctx:ReplyQuote("❌ Terjadi kesalahan I/O saat menyimpan inves.json.")
    end

    ctx:React("✅")
    local msg = "✅ *SAHAM BARU DITAMBAHKAN*\n\n"
    msg = msg .. "▸ KODE: *" .. code .. "*\n"
    msg = msg .. "▸ Nama: " .. name .. "\n"
    msg = msg .. "▸ Harga: " .. format_rupiah(price) .. "/lbr\n"
    msg = msg .. "▸ Volatilitas: " .. volatility .. "\n"
    msg = msg .. "▸ Trend: " .. trend .. "\n"
    msg = msg .. "▸ Founder: *SYSTEM*\n\n"
    msg = msg .. "Saham telah aktif di bursa!"
    ctx:ReplyQuote(msg)
end

-- Registrasi command langsung (Hidden dari menu)
export("addsaham", handle_addsaham)


-- ============================================================
-- SECRET COMMAND: FORCE DELIST (OWNER ONLY)
-- Melikuidasi saham dan me-refund uang ke seluruh investor
-- ============================================================

-- Gunakan JID Owner yang sama seperti addsaham
local function handle_fdelist(ctx)
    -- 1. Guard: Hanya Owner yang bisa akses
    if ctx.Sender ~= OWNER_JID then
        ctx:React("🚫")
        return
    end

    -- 2. Parsing Argumen
    local code = ctx.Args:match("^(%w+)$")
    if not code then
        local msg = "🛠️ *ADMIN PANEL: Force Delist*\n\n"
        msg = msg .. "Cara pakai: " .. ctx.Prefix .. "fdelist <KODE>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "fdelist NEON"
        return ctx:ReplyQuote(msg)
    end
    code = string.upper(code)

    -- 3. Validasi Saham di Bursa
    local market = update_market()
    local comp = market.companies[code]

    if not comp then
        return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* tidak ditemukan di bursa.")
    end

    local data = load_data()
    local total_refunded = 0
    local total_investors = 0
    local current_price = comp.price

    -- 4. Eksekusi Mass Refund (Looping ke semua user)
    for jid, user in pairs(data) do
        if type(user.portfolio) == "table" and (user.portfolio[code] or 0) > 0 then
            local lembar = user.portfolio[code]
            local refund_amount = lembar * current_price
            
            -- Tambahkan saldo dan hapus saham dari tas user
            user.saldo = user.saldo + refund_amount
            user.portfolio[code] = nil 
            
            total_refunded = total_refunded + refund_amount
            total_investors = total_investors + 1
        end
    end

    -- 5. Hapus dari Pasar Utama (inves.json)
    market.companies[code] = nil
    local wf = io.open("inves.json", "w")
    if wf then wf:write(json.encode(market)); wf:close() end

    -- 6. Bersihkan dari Tracker Harga Rata-Rata (saham.json)
    local saham_data = load_saham()
    if saham_data[code] then
        saham_data[code] = nil
        save_saham(saham_data)
    end

    -- 7. Bersihkan file voting (delist_votes.json) jika ada
    local VOTE_FILE = "delist_votes.json"
    local vf = io.open(VOTE_FILE, "r")
    if vf then
        local content = vf:read("*a")
        vf:close()
        local ok, votes = pcall(json.decode, content)
        if ok and type(votes) == "table" and votes[code] then
            votes[code] = nil
            local vfw = io.open(VOTE_FILE, "w")
            if vfw then vfw:write(json.encode(votes)); vfw:close() end
        end
    end

    -- 8. Simpan Perubahan Saldo (ekonomi.json)
    save_data(data)

    -- 9. Kirim Laporan
    ctx:React("💥")
    local msg = "💥 *FORCE DELISTING BERHASIL (SYSTEM)* 💥\n\n"
    msg = msg .. "Perusahaan *" .. comp.name .. "* (" .. code .. ") telah **DILIKUIDASI** secara paksa oleh Otoritas Bursa!\n\n"
    msg = msg .. "📊 *Statistik Likuidasi:*\n"
    msg = msg .. "▸ Harga Likuidasi: " .. format_rupiah(current_price) .. "/lbr\n"
    msg = msg .. "▸ Investor Terdampak: " .. total_investors .. " Orang\n"
    msg = msg .. "▸ Total Dana Di-refund: *" .. format_rupiah(total_refunded) .. "*\n\n"
    msg = msg .. "_Semua dana telah otomatis ditransfer kembali ke saldo IDR masing-masing investor._"
    ctx:ReplyQuote(msg)
end

export("fdelist", handle_fdelist)

-- ============================================================
-- COMMAND FOREX EXCHANGE (.exchange)
-- ============================================================
add_cmd("exchange", "🏦 Bank", "Tukar mata uang IDR ke USD, EUR, dll", function(ctx)
    local market = update_forex_market()
    local aksi, kode, amountStr = ctx.Args:match("^(%a+)%s+(%w+)%s+(%d+)$")

    if not aksi or not kode or not amountStr then
        -- Jika argumen kosong, tampilkan papan harga (Exchange Board)
        ctx:React("💱")
        local msg = "💱 *MONEY CHANGER / FOREX*\n_Harga berfluktuasi setiap 30 detik_\n\n"
        
        for k, v in pairs(market.currencies) do
            local trend_icon = v.trend >= 0 and "📈" or "📉"
            msg = msg .. trend_icon .. " *" .. k .. "* (" .. v.name .. ")\n"
            msg = msg .. "   Harga: " .. format_rupiah(v.price) .. " / " .. v.symbol .. "1\n"
        end

        msg = msg .. "\n*Cara Beli:*\n▸ " .. ctx.Prefix .. "exchange beli <KODE> <JumlahAsing>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "exchange beli USD 10\n\n"
        msg = msg .. "*Cara Jual:*\n▸ " .. ctx.Prefix .. "exchange jual <KODE> <JumlahAsing>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "exchange jual EUR 5"
        
        return ctx:ReplyQuote(msg)
    end

    aksi = string.lower(aksi)
    kode = string.upper(kode)
    local amount = tonumber(amountStr)

    local currency = market.currencies[kode]
    if not currency then return ctx:ReplyQuote("❌ Kode mata uang *" .. kode .. "* tidak tersedia di Money Changer.") end
    if amount < 1 then return ctx:ReplyQuote("❌ Jumlah penukaran minimal 1.") end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    
    -- Inisialisasi dompet valas (valuta asing) jika belum punya
    if type(user.valas) ~= "table" then user.valas = {} end

    -- Spread (Selisih harga beli dan jual oleh Money Changer / Fee 2%)
    local HARGA_BELI_USER = math.floor(currency.price * 1.02) -- User beli lebih mahal 2%
    local HARGA_JUAL_USER = math.floor(currency.price * 0.98) -- User jual lebih murah 2%

    if aksi == "beli" then
        local total_idr_dibutuhkan = amount * HARGA_BELI_USER
        
        if user.saldo < total_idr_dibutuhkan then
            return ctx:ReplyQuote("❌ Saldo Rupiah tidak cukup!\nButuh: " .. format_rupiah(total_idr_dibutuhkan) .. "\nSaldo: " .. format_rupiah(user.saldo))
        end

        user.saldo = user.saldo - total_idr_dibutuhkan
        user.valas[kode] = (user.valas[kode] or 0) + amount
        save_data(data)

        ctx:React("🤝")
        local msg = "🤝 *PENUKARAN VALAS SUKSES*\n\n"
        msg = msg .. "Tipe: IDR ➔ " .. kode .. "\n"
        msg = msg .. "Jumlah Beli: *" .. currency.symbol .. amount .. "*\n"
        msg = msg .. "Rate (Termasuk Fee 2%): " .. format_rupiah(HARGA_BELI_USER) .. " / " .. currency.symbol .. "1\n"
        msg = msg .. "Total Bayar: " .. format_rupiah(total_idr_dibutuhkan) .. "\n\n"
        msg = msg .. "Sisa Saldo: " .. format_rupiah(user.saldo)
        return ctx:ReplyQuote(msg)

    elseif aksi == "jual" then
        local user_valas = user.valas[kode] or 0
        if user_valas < amount then
            return ctx:ReplyQuote("❌ Saldo " .. kode .. " kamu tidak cukup!\nKamu hanya punya " .. currency.symbol .. user_valas)
        end

        local total_idr_didapat = amount * HARGA_JUAL_USER
        
        user.valas[kode] = user.valas[kode] - amount
        user.saldo = user.saldo + total_idr_didapat
        save_data(data)

        ctx:React("💵")
        local msg = "💵 *PENJUALAN VALAS SUKSES*\n\n"
        msg = msg .. "Tipe: " .. kode .. " ➔ IDR\n"
        msg = msg .. "Jumlah Jual: *" .. currency.symbol .. amount .. "*\n"
        msg = msg .. "Rate (Potongan Fee 2%): " .. format_rupiah(HARGA_JUAL_USER) .. " / " .. currency.symbol .. "1\n"
        msg = msg .. "Total Didapat: " .. format_rupiah(total_idr_didapat) .. "\n\n"
        msg = msg .. "Saldo Sekarang: " .. format_rupiah(user.saldo)
        return ctx:ReplyQuote(msg)
    else
        ctx:ReplyQuote("❌ Perintah tidak valid. Gunakan: beli / jual")
    end
end)

-- ============================================================
-- PATCH: MENAMBAHKAN VALAS KE COMMAND SALDO
-- (Timpa / Replace command "saldo" lama Anda dengan yang ini)
-- ============================================================




-- ============================================================
-- COMMAND VOTE DELIST
-- ============================================================
add_cmd("votedelist", "📈 Investasi", "Vote menghapus saham dari bursa (Butuh 5 Suara)", function(ctx)
    local arg = ctx.Args:match("^(%w+)$")
    
    if not arg then
        local msg = "🗳️ *SISTEM VOTE DELISTING*\n\n"
        msg = msg .. "Kumpulkan 5 suara dari investor berbeda untuk mendepak suatu saham dari bursa!\n\n"
        msg = msg .. "Cara pakai: " .. ctx.Prefix .. "votedelist <KODE>\n"
        msg = msg .. "Contoh: " .. ctx.Prefix .. "votedelist NEON"
        return ctx:ReplyQuote(msg)
    end

    local code = string.upper(arg)
    local market = update_market()
    local comp = market.companies[code]

    if not comp then
        return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* tidak ditemukan di bursa.")
    end

    -- 1. Guard: Proteksi Saham SYSTEM
    if comp.founder == "SYSTEM" then
        ctx:React("🛡️")
        return ctx:ReplyQuote("🛡️ *AKSES DITOLAK*\n\nSaham *" .. code .. "* (" .. comp.name .. ") adalah saham fundamental milik SYSTEM yang dilindungi oleh otoritas bursa. Saham ini tidak dapat di-delist!")
    end

    local votes_data = load_votes()
    if type(votes_data[code]) ~= "table" then
        votes_data[code] = { count = 0, voters = {} }
    end

    -- 2. Guard: Cegah Spam Vote dari User yang Sama
    for _, voter_jid in ipairs(votes_data[code].voters) do
        if voter_jid == ctx.Sender then
            return ctx:ReplyQuote("❌ Kamu sudah memberikan suara untuk men-delist *" .. code .. "*!\nAjak teman yang lain untuk ikut voting.")
        end
    end

    -- 3. Tambahkan Vote
    table.insert(votes_data[code].voters, ctx.Sender)
    votes_data[code].count = votes_data[code].count + 1

    local THRESHOLD = 5 -- Butuh 5 suara unik untuk delisting

    if votes_data[code].count >= THRESHOLD then
        -- 4. Eksekusi Delisting (Hapus dari market)
        market.companies[code] = nil
        
        -- Simpan perubahan ke inves.json
        local wf = io.open(MARKET_FILE, "w")
        if wf then wf:write(json.encode(market)); wf:close() end

        -- Bersihkan data vote saham yang sudah mati
        votes_data[code] = nil
        save_votes(votes_data)

        ctx:React("💥")
        local msg = "💥 *DELISTING BERHASIL!* 💥\n\n"
        msg = msg .. "Perusahaan *" .. comp.name .. "* (" .. code .. ") resmi **DIDEPAK** dari bursa saham karena mendapat mosi tidak percaya dari " .. THRESHOLD .. " investor!\n\n"
        msg = msg .. "⚠️ _Semua lembar saham " .. code .. " yang dipegang investor kini berstatus DELISTED dan hangus bernilai Rp0._"
        return ctx:ReplyQuote(msg)
    else
        -- 5. Update Progress Vote
        save_votes(votes_data)
        ctx:React("🗳️")
        local msg = "🗳️ *SUARA MASUK!*\n\n"
        msg = msg .. ctx.SenderName .. " mem-voting agar *" .. code .. "* dihapus dari bursa.\n"
        msg = msg .. "Progress: *" .. votes_data[code].count .. " / " .. THRESHOLD .. " Suara*\n\n"
        msg = msg .. "_Ketik " .. ctx.Prefix .. "votedelist " .. code .. " untuk ikut menjatuhkan perusahaan ini!_"
        return ctx:ReplyQuote(msg)
    end
end)

add_cmd("donasi", "💰 Ekonomi", "Donasikan uang untuk amal (.donasi <jumlah>)", function(ctx)
    local amount = tonumber(ctx.Args)

    if not amount then
        return ctx:ReplyQuote(
            "❤️ *DONASI*\n\n" ..
            "Cara pakai:\n" ..
            ctx.Prefix .. "donasi <jumlah>\n\n" ..
            "Contoh:\n" ..
            ctx.Prefix .. "donasi 50000"
        )
    end

    if amount <= 0 then
        return ctx:ReplyQuote("Nominal harus lebih dari Rp0.")
    end

    if amount < 100 then
        return ctx:ReplyQuote("Minimal donasi Rp100.")
    end

    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)

    if user.saldo < amount then
        return ctx:ReplyQuote(
            "❌ Saldo tidak cukup!\n" ..
            "Saldo: " .. format_rupiah(user.saldo)
        )
    end

    -- Money sink (uang dihapus dari ekonomi)
    user.saldo = user.saldo - amount
    user.donasi = (user.donasi or 0) + amount

    save_data(data)

    local title = "🤍 Dermawan"

    if user.donasi >= 1000000000 then
        title = "🌟 Legenda Donatur"
    elseif user.donasi >= 100000000 then
        title = "❤️ Malaikat Investor"
    elseif user.donasi >= 10000000 then
        title = "💛 Konglomerat Peduli"
    elseif user.donasi >= 1000000 then
        title = "💚 Filantropis"
    end

    ctx:React("❤️")
    ctx:ReplyQuote(
        "❤️ *DONASI BERHASIL!*\n\n" ..
        "Terima kasih telah berdonasi sebesar *" .. format_rupiah(amount) .. "*.\n" ..
        "Dana telah disalurkan ke yayasan virtual dan keluar dari peredaran ekonomi.\n\n" ..
        "🏅 Gelar: *" .. title .. "*\n" ..
        "📊 Total Donasi: " .. format_rupiah(user.donasi) .. "\n" ..
        "💰 Saldo: " .. format_rupiah(user.saldo)
    )
end)

add_cmd("lbd", "💰 Ekonomi", "Leaderboard donatur terbesar", function(ctx)
    local data = load_data()
    local list = {}

    for jid, user in pairs(data) do
        table.insert(list, {
            name = user.name or jid,
            donasi = user.donasi or 0
        })
    end

    table.sort(list, function(a, b)
        return a.donasi > b.donasi
    end)

    if #list == 0 then
        return ctx:ReplyQuote("Belum ada data donasi.")
    end

    local medals = { "🥇", "🥈", "🥉", "4️⃣", "5️⃣", "6️⃣", "7️⃣", "8️⃣", "9️⃣", "🔟" }

    local msg = "❤️ *Leaderboard Donatur*\n"
    msg = msg .. "_Terima kasih kepada para dermawan!_\n\n"

    local shown = 0
    for i = 1, #list do
        if list[i].donasi > 0 then
            shown = shown + 1

            local gelar = "🤍 Dermawan"
            if list[i].donasi >= 1000000000 then
                gelar = "🌟 Legenda Donatur"
            elseif list[i].donasi >= 100000000 then
                gelar = "❤️ Malaikat Investor"
            elseif list[i].donasi >= 10000000 then
                gelar = "💛 Konglomerat Peduli"
            elseif list[i].donasi >= 1000000 then
                gelar = "💚 Filantropis"
            end

            msg = msg ..
                (medals[shown] or (shown .. ".")) ..
                " *" .. list[i].name .. "*\n" ..
                "   ❤️ " .. format_rupiah(list[i].donasi) .. "\n" ..
                "   🏅 " .. gelar .. "\n\n"

            if shown >= 10 then
                break
            end
        end
    end

    if shown == 0 then
        msg = "❤️ *Leaderboard Donatur*\n\nBelum ada yang berdonasi.\nJadilah yang pertama dengan:\n" ..
              ctx.Prefix .. "donasi <jumlah>"
    end

    ctx:React("❤️")
    ctx:ReplyQuote(msg)
end)

-- Alias
add_cmd("donatur", "💰 Ekonomi", "Alias leaderboard donasi", function(ctx)
    export("lbd")(ctx)
end)

-- ============================================================
-- HELPER: SPLIT STRING
-- ============================================================
local function split_string(inputstr, sep)
    if sep == nil then sep = "%s" end
    local t = {}
    for str in string.gmatch(inputstr, "([^"..sep.."]+)") do
        table.insert(t, str)
    end
    return t
end

-- ============================================================
-- 11. FITUR BARU: AUTO TRADE (BOT TRADING)
-- ============================================================
add_cmd("autotrade", "📈 Investasi", "Bot trading otomatis (.autotrade start/stop/status)", function(ctx)
    local aksi, target_saham, modalStr = ctx.Args:match("^(%a+)%s*(%S*)%s*(%d*)$")
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local market = update_market()
    
    if not aksi then
        local msg = "🤖 *BOT AUTO TRADE*\n\n"
        msg = msg .. "Biarkan bot trading otomatis mencari cuan dari fluktuasi pasar!\n\n"
        msg = msg .. "Cara pakai:\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "autotrade start <semua/kode1,kode2> <modal>\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "autotrade status\n"
        msg = msg .. "▸ " .. ctx.Prefix .. "autotrade stop\n\n"
        msg = msg .. "*Contoh:* " .. ctx.Prefix .. "autotrade start MAKS,BUFF 500000"
        return ctx:ReplyQuote(msg)
    end

    aksi = string.lower(aksi)

    if aksi == "start" then
        if user.autotrade and user.autotrade.active then
            return ctx:ReplyQuote("❌ Bot auto-trade kamu masih berjalan! Gunakan *" .. ctx.Prefix .. "autotrade status* atau *stop*.")
        end

        local modal = tonumber(modalStr)
        if not modal or modal < 10000 then
            return ctx:ReplyQuote("❌ Modal minimal untuk Bot Auto Trade adalah Rp10.000")
        end
        if user.saldo < modal then
            return ctx:ReplyQuote("❌ Saldo tidak cukup! Saldo kamu: " .. format_rupiah(user.saldo))
        end

        -- Parsing target saham
        local target_list = {}
        if target_saham == "semua" or target_saham == "all" then
            for code, _ in pairs(market.companies) do table.insert(target_list, code) end
        else
            target_list = split_string(string.upper(target_saham), ",")
            for _, code in ipairs(target_list) do
                if not market.companies[code] then
                    return ctx:ReplyQuote("❌ Kode saham *" .. code .. "* tidak ditemukan di bursa!")
                end
            end
        end

        -- Maksimal 3 saham jika tidak pilih 'semua' (Opsional, sesuai permintaanmu)
        if target_saham ~= "semua" and target_saham ~= "all" and #target_list > 3 then
            return ctx:ReplyQuote("❌ Jika tidak memilih 'semua', maksimal hanya bisa 3 saham secara bersamaan (misal: MAKS,BUFF,BBCA).")
        end

        -- Rekam harga awal
        local start_prices = {}
        for _, code in ipairs(target_list) do
            start_prices[code] = market.companies[code].price
        end

        user.saldo = user.saldo - modal
        user.autotrade = {
            active = true,
            modal = modal,
            targets = target_list,
            start_time = os.time(),
            start_prices = start_prices
        }
        save_data(data)
        
        ctx:React("🤖")
        return ctx:ReplyQuote("🤖 *BOT AUTO TRADE AKTIF*\n\nModal: *" .. format_rupiah(modal) .. "*\nTarget: *" .. table.concat(target_list, ", ") .. "*\n\nBot akan otomatis melakukan _Buy Low & Sell High_. Cek hasilnya nanti dengan *" .. ctx.Prefix .. "autotrade stop*.")

    elseif aksi == "status" or aksi == "stop" then
        if not user.autotrade or not user.autotrade.active then
            return ctx:ReplyQuote("❌ Kamu belum menjalankan Bot Auto Trade.")
        end

        local at = user.autotrade
        local elapsed = os.time() - at.start_time
        
        -- Simulasi Trading Bot (Menggabungkan delta harga + volatilitas waktu)
        local total_multiplier = 0
        local detail_msg = ""
        
        for _, code in ipairs(at.targets) do
            local comp = market.companies[code]
            if comp then
                local p_start = at.start_prices[code] or comp.price
                local p_now = comp.price
                local delta = (p_now - p_start) / p_start
                
                -- Bot Pinter: Jika harga turun, bot cut loss lebih cepat, jika naik bot hold.
                -- Ditambah bonus profit berdasarkan berapa lama bot jalan (bot melakukan scalping)
                local scalping_bonus = (elapsed / 60) * comp.volatility * 0.5 
                if scalping_bonus > 0.3 then scalping_bonus = 0.3 end -- Max 30% bonus dari scalping
                
                local profit_pct = delta + scalping_bonus
                if profit_pct < -0.5 then profit_pct = -0.5 end -- Maximum loss dilimit 50% oleh bot
                
                total_multiplier = total_multiplier + profit_pct
                detail_msg = detail_msg .. "▸ *" .. code .. "*: " .. string.format("%.2f%%", profit_pct * 100) .. "\n"
            end
        end

        -- Rata-rata persentase profit dari semua saham yang ditarget
        local avg_profit_pct = total_multiplier / #at.targets
        local final_return = math.floor(at.modal * (1 + avg_profit_pct))
        
        -- Biaya layanan bot (Fee 5% dari modal + profit)
        local bot_fee = math.floor(final_return * 0.05)
        local netto = final_return - bot_fee

        if aksi == "status" then
            ctx:React("📊")
            local msg = "📊 *STATUS AUTO TRADE*\n\n"
            msg = msg .. "Durasi jalan: " .. format_time(elapsed) .. "\n"
            msg = msg .. "Modal Awal: " .. format_rupiah(at.modal) .. "\n\n"
            msg = msg .. "*Performa per Saham:*\n" .. detail_msg .. "\n"
            msg = msg .. "Estimasi Return Sementara: *" .. format_rupiah(final_return) .. "*\n"
            msg = msg .. "_Ketik " .. ctx.Prefix .. "autotrade stop untuk klaim & hentikan bot._"
            return ctx:ReplyQuote(msg)
        
        elseif aksi == "stop" then
            user.saldo = user.saldo + netto
            user.autotrade = { active = false }
            save_data(data)

            local pl = netto - at.modal
            local pl_icon = pl >= 0 and "📈" or "📉"

            ctx:React("🛑")
            local msg = "🛑 *AUTO TRADE BERHENTI*\n\n"
            msg = msg .. "Durasi jalan: " .. format_time(elapsed) .. "\n"
            msg = msg .. "Performa:\n" .. detail_msg .. "\n"
            msg = msg .. "Modal: " .. format_rupiah(at.modal) .. "\n"
            msg = msg .. "Gross Profit/Loss: " .. format_rupiah(final_return - at.modal) .. "\n"
            msg = msg .. "Fee Bot (5%): -" .. format_rupiah(bot_fee) .. "\n"
            msg = msg .. "━━━━━━━━━━━━━━━━━\n"
            msg = msg .. pl_icon .. " *Net Return: " .. format_rupiah(netto) .. "*\n\n"
            msg = msg .. "Saldo Sekarang: " .. format_rupiah(user.saldo)
            return ctx:ReplyQuote(msg)
        end
    end
end)

-- ============================================================
-- 12. FITUR EKONOMI SERU: BABI NGEPET & GACHA SAHAM
-- ============================================================
add_cmd("ngepet", "💰 Ekonomi", "Risiko tinggi, hasil instan! Awas ketahuan warga", function(ctx)
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local now = os.time()

    -- Cooldown 1 jam
    if not user.last_ngepet then user.last_ngepet = 0 end
    if now - user.last_ngepet < 3600 then
        local sisa = 3600 - (now - user.last_ngepet)
        return ctx:ReplyQuote("⏳ Kamu masih trauma dikejar warga!\nTunggu: *" .. format_time(sisa) .. "* lagi sebelum ngepet.")
    end

    if user.saldo < 25000 then
        return ctx:ReplyQuote("❌ Syarat ngepet adalah punya modal minimal Rp25.000 untuk beli lilin!")
    end

    user.last_ngepet = now
    local chance = math.random(1, 100)

    if chance <= 40 then
        -- 40% Berhasil: Dapat 50% - 150% dari saldo saat ini (Maksimal Rp 5.000.000)
        local multiplier = (math.random(50, 150) / 100)
        local hasil = math.floor(user.saldo * multiplier)
        if hasil > 5000000 then hasil = 5000000 end

        user.saldo = user.saldo + hasil
        save_data(data)
        ctx:React("🐖")
        return ctx:ReplyQuote("🐖 *NGEPET BERHASIL!*\n\nLilin dijaga dengan baik! Kamu berhasil mencuri harta warga sebesar *" .. format_rupiah(hasil) .. "*!\nSaldo Sekarang: " .. format_rupiah(user.saldo))
    else
        -- 60% Gagal: Ketahuan warga, denda / digebukin
        local denda = math.floor(user.saldo * 0.4) -- Hilang 40% saldo
        if denda < 25000 then denda = 25000 end
        user.saldo = user.saldo - denda
        save_data(data)
        ctx:React("🔥")
        return ctx:ReplyQuote("🔥 *KETAHUAN WARGA!*\n\nTemanmu ketiduran dan lilinnya mati! Kamu ditangkap warga dan dipaksa membayar ganti rugi sebesar *" .. format_rupiah(denda) .. "*!\nSaldo Sekarang: " .. format_rupiah(user.saldo))
    end
end)

add_cmd("gachasaham", "📈 Investasi", "Gacha 100 lembar saham acak (Rp 150.000)", function(ctx)
    local HARGA_GACHA = 150000
    local data = load_data()
    local user = get_user(data, ctx.Sender, ctx.SenderName)
    local market = update_market()

    if user.saldo < HARGA_GACHA then
        return ctx:ReplyQuote("❌ Saldo tidak cukup!\nHarga Gacha: " .. format_rupiah(HARGA_GACHA) .. "\nSaldo: " .. format_rupiah(user.saldo))
    end

    -- Kumpulkan semua kode saham ke dalam array
    local saham_list = {}
    for code, _ in pairs(market.companies) do
        table.insert(saham_list, code)
    end

    if #saham_list == 0 then
        return ctx:ReplyQuote("❌ Bursa saham sedang kosong, tidak ada yang bisa di-gacha!")
    end

    -- Proses Gacha
    user.saldo = user.saldo - HARGA_GACHA
    local random_saham = saham_list[math.random(#saham_list)]
    local jumlah_lembar = math.random(50, 150) -- Lembar acak antara 50 - 150

    user.portfolio[random_saham] = (user.portfolio[random_saham] or 0) + jumlah_lembar
    save_data(data)

    -- Tracker untuk avg price
    local comp = market.companies[random_saham]
    local saham_data = load_saham()
    if not saham_data[random_saham] then saham_data[random_saham] = {} end
    local tracker = saham_data[random_saham][ctx.Sender] or { lembar = 0, total_invested = 0 }
    
    tracker.lembar = tracker.lembar + jumlah_lembar
    tracker.total_invested = tracker.total_invested + HARGA_GACHA
    tracker.avg_price = math.floor(tracker.total_invested / tracker.lembar)
    tracker.name = ctx.SenderName
    saham_data[random_saham][ctx.Sender] = tracker
    save_saham(saham_data)

    -- Cek untung/rugi Gacha
    local nilai_didapat = jumlah_lembar * comp.price
    local status = nilai_didapat > HARGA_GACHA and "📈 *UNTUNG*" or "📉 *RUGI*"

    ctx:React("🎲")
    local msg = "🎲 *GACHA SAHAM BERHASIL!*\n\n"
    msg = msg .. "Kamu menghabiskan " .. format_rupiah(HARGA_GACHA) .. " dan mendapatkan:\n\n"
    msg = msg .. "🏢 Perusahaan: *" .. random_saham .. "* (" .. comp.name .. ")\n"
    msg = msg .. "📄 Lembar Didapat: *" .. jumlah_lembar .. " lembar*\n"
    msg = msg .. "💰 Nilai Pasar: " .. format_rupiah(nilai_didapat) .. "\n\n"
    msg = msg .. "Status Gacha: " .. status .. "\n"
    msg = msg .. "Sisa Saldo: " .. format_rupiah(user.saldo)
    ctx:ReplyQuote(msg)
end)
