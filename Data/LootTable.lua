-- Guild Gate — raid and dungeon bosses with notable drops (0.1.0-alpha.37).
-- Used by the loot wishlist and the boss loot view. Not a full loot
-- table: each boss lists a few well-known drops, and members can wish
-- for any other item by typing its name. Instance ids match the
-- ready-made activity templates (Data/Templates.lua), so an activity
-- made from the Molten Core template knows its bosses.
local ADDON, GW = ...
local pcall = (GW.Compat and GW.Compat.PlainPCall) or pcall -- hotfix: secret-safe: secret client values come back as nil
local Loot = {}
GW.Data = GW.Data or {}
GW.Data.Loot = Loot

local function B(name, ...) return { name = name, items = { ... } } end

Loot.INSTANCES = {
    { id = "dm", name = "Deadmines", bosses = {
        B("Rhahk'Zor"), B("Sneed's Shredder"), B("Gilnid"),
        B("Mr. Smite", "Smite's Mighty Hammer"), B("Captain Greenskin"),
        B("Edwin VanCleef", "Cruel Barb", "Cape of the Brotherhood", "Blackened Defias Armor"),
        B("Cookie", "Cookie's Tenderizer", "Cookie's Stirring Rod"),
    } },
    { id = "wc", name = "Wailing Caverns", bosses = {
        B("Lady Anacondra"), B("Lord Cobrahn"), B("Kresh"), B("Lord Pythas"),
        B("Skum"), B("Lord Serpentis"), B("Verdan the Everliving"), B("Mutanus the Devourer"),
    } },
    { id = "stocks", name = "The Stockade", bosses = {
        B("Targorr the Dread"), B("Kam Deepfury"), B("Hamhock"), B("Bazil Thredd"),
        B("Dextren Ward"), B("Bruegal Ironknuckle"),
    } },
    { id = "sm", name = "Scarlet Monastery", bosses = {
        B("Interrogator Vishas"), B("Bloodmage Thalnos"), B("Houndmaster Loksey"),
        B("Arcanist Doan", "Illusionary Rod", "Robe of Doan", "Mantle of Doan"),
        B("Herod", "Ravager", "Herod's Shoulder", "Raging Berserker's Helm"),
        B("Scarlet Commander Mograine", "Mograine's Might"),
        B("High Inquisitor Whitemane", "Whitemane's Chapeau", "Triune Amulet"),
    } },
    { id = "ubrs", name = "Upper Blackrock Spire", bosses = {
        B("Pyroguard Emberseer"),
        B("Warchief Rend Blackhand", "Dal'Rend's Sacred Charge", "Dal'Rend's Tribal Guardian"),
        B("The Beast"), B("General Drakkisath"),
    } },
    { id = "zg", name = "Zul'Gurub", bosses = {
        B("High Priestess Jeklik"), B("High Priest Venoxis"), B("High Priestess Mar'li"),
        B("Bloodlord Mandokir"), B("High Priest Thekal"), B("High Priestess Arlokk"),
        B("Jin'do the Hexxer"),
        B("Hakkar", "Bloodcaller", "Zin'rokh, Destroyer of Worlds", "Ancient Hakkari Manslayer", "Gurubashi Dwarf Destroyer"),
    } },
    { id = "aq20", name = "Ruins of Ahn'Qiraj", bosses = {
        B("Kurinnaxx"), B("General Rajaxx"), B("Moam"), B("Buru the Gorger"),
        B("Ayamiss the Hunter"), B("Ossirian the Unscarred"),
    } },
    { id = "mc", name = "Molten Core", bosses = {
        B("Lucifron"),
        B("Magmadar", "Striker's Mark", "Earthshaker", "Medallion of Steadfast Might", "Eskhandar's Right Claw"),
        B("Gehennas"),
        B("Garr", "Aurastone Hammer", "Brutality Blade", "Drillborer Disk", "Gutgore Ripper"),
        B("Shazzrah"),
        B("Baron Geddon", "Seal of the Archmagus"),
        B("Golemagg the Incinerator", "Azuresong Mageblade", "Staff of Dominance", "Blastershot Launcher", "Sulfuron Ingot"),
        B("Sulfuron Harbinger"), B("Majordomo Executus"),
        B("Ragnaros", "Band of Accuria", "Bonereaver's Edge", "Perdition's Blade", "Spinal Reaper",
            "Crown of Destruction", "Onslaught Girdle", "Cloak of the Shrouded Mists", "Dragon's Blood Cape",
            "Choker of the Fire Lord", "Eye of Sulfuras"),
    } },
    { id = "ony", name = "Onyxia's Lair", bosses = {
        B("Onyxia", "Head of Onyxia", "Vis'kag the Bloodletter", "Deathbringer", "Ancient Cornerstone Grimoire",
            "Ring of Binding", "Sapphiron Drape", "Shard of the Scale", "Eskhandar's Collar", "Mature Black Dragon Sinew"),
    } },
    { id = "bwl", name = "Blackwing Lair", bosses = {
        B("Razorgore the Untamed"), B("Vaelastrasz the Corrupt"), B("Broodlord Lashlayer"),
        B("Firemaw"), B("Ebonroc"), B("Flamegor"),
        B("Chromaggus", "Chromatically Tempered Sword", "Ashjre'thul, Crossbow of Smiting"),
        B("Nefarian", "Ashkandi, Greatsword of the Brotherhood", "Lok'amir il Romathis", "Staff of the Shadow Flame",
            "Crul'shorukh, Edge of Chaos", "Neltharion's Tear", "Prestor's Talisman of Connivance"),
    } },
    { id = "wboss", name = "World bosses", bosses = {
        B("Azuregos", "Typhoon", "Snowblind Shoes", "Fang of the Mystics", "Crystal Adorned Crown",
            "Unmelting Ice Girdle", "Leggings of Arcane Supremacy", "Mature Blue Dragon Sinew"),
        B("Lord Kazzak", "Empyrean Demolisher", "Infernal Headcage", "Blacklight Bracer", "Ring of Entropy"),
    } },
}

local byId = {}
do
    local i
    for i = 1, #Loot.INSTANCES do byId[Loot.INSTANCES[i].id] = Loot.INSTANCES[i] end
end

function Loot.Get(id)
    if type(id) ~= "string" then return nil end
    return byId[id]
end

function Loot.Boss(instId, idx)
    local inst = byId[instId or ""]
    idx = tonumber(idx)
    if not inst or not idx then return nil end
    return inst.bosses[idx]
end

function Loot.BossName(instId, idx)
    local b = Loot.Boss(instId, idx)
    return b and b.name or nil
end

-- The instance an activity is for: its template id first, else a
-- title that names the instance ("Molten Core run", "MC Friday").
function Loot.ForActivity(act)
    if type(act) ~= "table" then return nil end
    if type(act.template) == "string" and byId[act.template] then return byId[act.template] end
    local title = act.title
    if GW.Compat and GW.Compat.Plain then title = GW.Compat.Plain(title) end
    if type(title) ~= "string" or title == "" then return nil end
    local low = string.lower(title)
    local i
    for i = 1, #Loot.INSTANCES do
        local inst = Loot.INSTANCES[i]
        if low:find(string.lower(inst.name), 1, true) then return inst end
    end
    local word
    for word in low:gmatch("[%w']+") do
        if byId[word] then return byId[word] end
        if word == "onyxia" then return byId.ony end
    end
    return nil
end

-- Find which boss of an instance drops an item (curated list only).
function Loot.BossOf(instId, item)
    local inst = byId[instId or ""]
    if not inst or type(item) ~= "string" then return nil end
    local low = string.lower(item)
    local b, i
    for b = 1, #inst.bosses do
        local items = inst.bosses[b].items
        for i = 1, #items do
            if string.lower(items[i]) == low then return b end
        end
    end
    return nil
end
