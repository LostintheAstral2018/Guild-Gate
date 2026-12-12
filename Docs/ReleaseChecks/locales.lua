local root=...
local checks=0
local function check(v,label) checks=checks+1;assert(v,label) end
local function loadLocale(locale)
    GetLocale=function() return locale end
    local GW={Compat={Plain=function(v) return v end}}
    for _,file in ipairs({'Locales/enUS.lua','Locales/Hall.lua','Locales/esES.lua','Locales/Interface.lua','Core/Time.lua'}) do
        assert(loadfile(root..'/'..file))('GuildWaystation',GW)
    end
    return GW
end
local en=loadLocale('enUS')
local function formats(s)
    local out={}
    s=s:gsub('%%%%','')
    for spec in s:gmatch('%%[-+ #0]*%d*%.?%d*[a-zA-Z]') do out[#out+1]=spec end
    return table.concat(out,'|')
end
for _,locale in ipairs({'esES','esMX'}) do
    local GW=loadLocale(locale)
    for key,value in pairs(en.L) do
        if type(value)=='string' then
            check(type(GW.L[key])=='string',locale..' missing '..key)
            check(formats(value)==formats(GW.L[key]),locale..' placeholder mismatch '..key)
            local args={}
            for spec in value:gmatch('%%[-+ #0]*%d*%.?%d*[a-zA-Z]') do
                args[#args+1]=spec:sub(-1)=='s' and 'Guildmate' or 2
            end
            local ok=pcall(string.format,GW.L[key],table.unpack(args))
            check(ok,locale..' formatting error '..key)
        end
    end
    check(GW.L.NAV_MEMBERS=='Miembros' and GW.L.HallProjects.tab=='Proyectos','shared and Hall locale resources compose')
    local T=GW.Time
    local today={year=2026,month=11,day=23,wday=2}
    local function dateIs(text,y,m,d)
        local yy,mm,dd=T.ParseDate(text,today)
        check(yy==y and mm==m and dd==d,locale..' date '..text)
    end
    dateIs('mañana',2026,11,24)
    dateIs('MIÉRCOLES',2026,11,25)
    dateIs('próximo lunes',2026,11,30)
    dateIs('18 de diciembre de 2026',2026,12,18)
    dateIs('2026-12-18',2026,12,18)
    dateIs('1/12/2026',2026,12,1)
    dateIs('mar',2026,11,24)
    dateIs('18 mar',2027,3,18)
    check(T.ParseDate('29 febrero 2026',today)==nil,'invalid translated date rejected')
    local h,m=T.ParseClock('8:30 p. m.')
    check(h==20 and m==30,'Spanish afternoon clock input')
    h,m=T.ParseClock('mediodía');check(h==12 and m==0,'Spanish noon')
    h,m=T.ParseClock('medianoche');check(h==0 and m==0,'Spanish midnight')
    check(T.DayShort(4)=='mié' and T.MonthName(12)=='diciembre','calendar headings localized')
end
local other=loadLocale('deDE')
check(other.L.NAV_MEMBERS==en.L.NAV_MEMBERS,'unsupported locale has explicit English fallback')
local y,m,d=en.Time.ParseDate('1/12/2026',{year=2026,month=11,day=23,wday=2})
check(y==2026 and m==1 and d==12,'English numeric date interpretation preserved')
print(checks..' locale and date assertions passed (esES, esMX and English fallback; no native linguistic review)')
