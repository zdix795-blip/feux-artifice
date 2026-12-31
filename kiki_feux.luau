--!nocheck
-- FEUX D'ARTIFICE pour GTA VI (VISE) - V1, par kiki et zdix
--   KIKI MENU (F8) > Feux d'artifice ; E (ou croix droite a la manette) : poser, puis lancer
-- Sons reels, domaine public CC0 (freesound.org) : Rudmer_Rotteveel, j1987, LukaCafuka, 16FThumaF. Modeles 3D faits par nous.
---------------------------------------------------------------- lien avec KIKI MENU (kiki_menu.luau, obligatoire)
-- le menu demande sa fiche a chaque mod et lui renvoie les choix du joueur
local Kiki: any = { menu = false, ouvert = false, langue = 1, nom = "F8", lignes = function(): { any } return {} end, agir = {}, fiche = {} }
do
    local ID = "feux"
    local TOUCHES: { any } = { -- origine 0 : aucune touche tant que le joueur n'en choisit pas
        { id = "action", origine = 0x45, fr = "poser / lancer", en = "place / launch" },
        { id = "evenement", origine = 0, fr = "l'événement", en = "the event" },
    }
    local par_id: { [string]: any } = {}
    for _, a in TOUCHES do
        a.vk = a.origine
        par_id[a.id] = a
    end
    pcall(function()
        local s = vise.storage.get("raccourcis")
        if type(s) == "table" then
            for id, vk in s do
                if par_id[id] ~= nil and type(vk) == "number" then
                    par_id[id].vk = vk
                end
            end
        end
    end)
    local function garder()
        pcall(function()
            local s = {}
            for _, a in TOUCHES do
                s[a.id] = a.vk
            end
            vise.storage.set("raccourcis", s)
        end)
    end
    function Kiki.T(fr: string, en: string): string
        return if Kiki.langue == 1 then fr else en
    end
    function Kiki.touche(id: string): boolean
        local vk = par_id[id].vk
        return Kiki.menu and not Kiki.ouvert and vk > 0 and vise.input.just_pressed(vk)
    end
    function Kiki.vk(id: string): number
        return par_id[id].vk
    end
    function Kiki.tenue(id: string): boolean
        local vk = par_id[id].vk
        return Kiki.menu and not Kiki.ouvert and vk > 0 and vise.input.is_down(vk)
    end
    local vu = 0
    -- vrai quand la partie est vraiment a l'ecran : ecran allume et camera de jeu sur le joueur depuis 2 s (avant, un message passerait inapercu). A appeler 2 fois par seconde.
    function Kiki.arrive(): boolean
        local n = vise.native
        local ok, moi = pcall(n.call, "PLAYER::PLAYER_PED_ID", "->h")
        if not ok or type(moi) ~= "string" or not n.handle_valid(moi) then
            vu = 0
            return false
        end
        local a, x, y, z = pcall(n.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", moi, true)
        local b, cx, cy, cz = pcall(n.call, "CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
        local e1, allume = pcall(n.call, "CAMERA::IS_SCREEN_FADED_IN", "->b") -- ecran noir du chargement : non
        local e2, enjeu = pcall(n.call, "CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b") -- camera d'arrivee en ville : non
        local pres = a and b and type(x) == "number" and type(cx) == "number" and (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2 < 400 and not (e1 and allume == false) and not (e2 and enjeu == false)
        vu = if pres then vu + 1 else 0
        return vu >= 4
    end
    function Kiki.defaut(id: string): boolean
        return par_id[id].vk == par_id[id].origine
    end
    local file: { any } = {}
    local x: any = (vise :: any).exports
    if type(x) == "table" then
        x.provide("kiki." .. ID .. ".fiche", function(langue: number)
            Kiki.langue = if langue == 2 then 2 else 1
            local l = Kiki.lignes()
            for _, a in TOUCHES do
                table.insert(l, { id = "touche:" .. a.id, genre = "touche", texte = Kiki.T(a.fr, a.en), vk = a.vk, vide = a.origine == 0 })
            end
            local f = { v = 1, lignes = l }
            for k, v in Kiki.fiche do
                f[k] = if type(v) == "function" then v() else v
            end
            return f
        end)
        x.provide("kiki." .. ID .. ".agir", function(id: string, val: any)
            table.insert(file, { id, val })
        end)
    end
    local t = 0.0
    function Kiki.vivre(dt: number) -- appele en premier a chaque image
        t -= dt
        if t <= 0 then
            t = 0.05
            Kiki.menu, Kiki.ouvert = false, false
            if type(x) == "table" and x.has("kiki.menu") then
                local ok, m = pcall(x.call, "kiki.menu")
                if ok and type(m) == "table" then
                    Kiki.menu, Kiki.ouvert, Kiki.langue, Kiki.nom = true, m.ouvert, m.langue, m.touche
                end
            end
        end
        while #file > 0 do
            local q = table.remove(file, 1)
            local id, val = q[1], q[2]
            if string.sub(id, 1, 7) == "touche:" and par_id[string.sub(id, 8)] ~= nil and type(val) == "number" then
                par_id[string.sub(id, 8)].vk = val
                garder()
            elseif id == "origine" then
                for _, a in TOUCHES do
                    a.vk = a.origine
                end
                garder()
            elseif Kiki.agir[id] ~= nil then
                Kiki.agir[id](val)
            end
        end
    end
    Kiki.absent = "needs the KIKI MENU mod (gta6-mods.fr) / il te faut le mod KIKI MENU (gta6-mods.fr)"
end
-- FEUX D'ARTIFICE : moteur commun de tous les feux (kiki et zdix)
local function call(n: string, s: string, ...): (boolean, ...any) return pcall(vise.native.call, n, s, ...) end
local function temps(): number local _, t = call("MISC::GET_GAME_TIMER", "->i32") return t / 1000 end
local rnd = math.random
local SON = "sounds/feux/"
-- ===== reserve de pieces : chaque image d'un feu est une piece, prise puis rendue =====
local STOCK, attente, prets, total, manque = {} :: any, {} :: any, 0, 0, 0
local COMPTE = nil :: any -- table : on compte les pieces au lieu de les demander
local function voir(p: any, oui: boolean) if p.vis ~= oui then p.vis = oui call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p.h, oui) end end
local function vouloir(nom: string, n: number) if COMPTE then COMPTE[nom] = (COMPTE[nom] or 0) + n return end local s = STOCK[nom] or {} STOCK[nom] = s while #s < n do table.insert(s, { nom = nom, vis = false }) total += 1 end end
local function serie(pre: string, de: number, a: number, n: number) for k = de, a do vouloir(string.format("fa_%s%02d", pre, k), n) end end
local function charger(x: number, y: number, z: number) -- a appeler jusqu'a prets == total
    for i = #attente, 1, -1 do
        local p = attente[i] local ok, st, h = call("VISE::_CREATE_RESULT", "u32->i32,h", p.dem)
        if ok and st == 2 then
            p.h = h prets += 1 call("VISE::_CREATE_RELEASE", "u32->", p.dem) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
            call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false) call("ENTITY::SET_ENTITY_LOD_DIST", "h,i32->", h, 5000) call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false) table.remove(attente, i)
        elseif ok and st == 3 then p.dem = nil p.refus = (p.refus or 0) + 1 table.remove(attente, i) end
    end
    for _, s in STOCK do for _, p in s do
        if #attente >= 8 then return end
        if not p.h and not p.dem and (p.refus or 0) < 4 then local ok, r = call("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", vise.mm3_64(p.nom), x, y, z, false) if ok and type(r) == "number" and r > 0 then p.dem = r table.insert(attente, p) else return end end
    end end
end
local function vider() for _, s in STOCK do for _, p in s do if p.h then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(p.h)) p.h = nil end end end STOCK = {} prets = 0 total = 0 end
-- efface sans a-coup : on cache tout, on attend, puis quelques pieces par image
local function ranger()
    local L = {} for _, s in STOCK do for _, p in s do p.pris = true if p.h then voir(p, false) table.insert(L, p) end end end
    vise.wait(600) for i, p in L do if p.h then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(p.h)) p.h = nil end if i % 3 == 0 then vise.wait(0) end end
    STOCK = {} prets = 0 total = 0
end
local function prendre(nom: string): any for _, p in STOCK[nom] or {} do if p.h and not p.pris then p.pris = true return p end end manque += 1 return nil end
local function rendre(p: any) if p then p.pris = false voir(p, false) end end
local function mettre(p: any, x: number, y: number, z: number, s: number, cap: number?, inc: number?)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.h, x, y, z, false, false, false, 0.0)
    if cap then call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", p.h, math.rad(inc or 0), 0, math.rad(cap), 2, false) end -- en radians
    if p.ech ~= s then p.ech = s call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", p.h, s) end voir(p, true)
end
local function au(s: any, cle: string, nom: string): any -- la piece "nom" pour ce tir ; rend celle d'avant
    local v = s[cle] if v and v.nom == nom then return v end rendre(v) s[cle] = prendre(nom) return s[cle]
end
local function lampe(x: number, y: number, z: number, c: any, portee: number, force: number) if force > 1 then call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, c[1], c[2], c[3], portee, force) end end
-- ===== sons : ils arrivent avec le retard de la distance =====
local OEIL, plus = { 0, 0, 0 }, {} :: any
local function apres(d: number, f: any) table.insert(plus, { t = temps() + d, f = f }) end
local VOL, LIMITE, SOBRE, recents = 1, nil :: any, false, {} :: any -- evenement : moins de sons par seconde, moins de lumieres
local function bruit(nom: string, x: number, y: number, z: number, v: number, pres: number?, loin: number?)
    if LIMITE then local t = temps() while recents[1] and t - recents[1] > 1 do table.remove(recents, 1) end if #recents >= LIMITE then return end table.insert(recents, t) end v *= VOL
    local d = math.sqrt((x - OEIL[1]) ^ 2 + (y - OEIL[2]) ^ 2 + (z - OEIL[3]) ^ 2) apres(d / 340, function() pcall(vise.audio.play_at, SON .. nom .. ".wav", x, y, z, { volume = v, near = pres or 160, far = loin or 900 }) end)
end
-- ===== memes calculs que pieces.py =====
local function ray(t: number): number return 1 - math.exp(-1.75 * t) end
local function doux(u: number): number u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local BLANC, ROUGE, OR, ROSE, VERT, BLEU, VIOLET, TURQ, ORANGE = { 255, 246, 235 }, { 255, 36, 18 }, { 255, 165, 55 }, { 255, 70, 150 }, { 50, 255, 70 }, { 45, 100, 255 }, { 165, 50, 255 }, { 40, 240, 225 }, { 255, 95, 15 }
local TB, TH = { .06, .14, .24, .36, .5, .68, .9, 1.15, 1.45, 1.8, 2.15, 2.5 }, { .06, .14, .25, .4, .58, .8, 1.05, 1.4, 1.8, 2.25, 2.7 }
-- pre : pieces ; G : chute ; R : rayon ; eteint, fin : secondes ; sol : couleur du ciel et du sol ; force : eclat des etincelles
local TEINTES = { ROUGE, VERT, BLEU, VIOLET, OR, ROSE, BLANC, TURQ } -- pivoines 1 a 6
local BOULE = {
    chrysantheme = { pre = "a", T = { .05, .12, .2, .3, .42, .56, .72, .9, 1.1, 1.32, 1.56, 1.82, 2.1, 2.4, 2.72, 3.06, 3.42, 3.8 }, G = 3.4, R = 52, eteint = 2.9, fin = 4.0, sol = ROUGE, sol2 = OR, quand = 1.5, force = 1.3, crep = 2.75 },
    pivoine = { pre = "b", T = TB, G = 3.4, R = 46, eteint = 1.7, fin = 2.65, force = 1.6 },
    saule = { pre = "w", T = { .06, .14, .26, .42, .62, .86, 1.15, 1.5, 1.9, 2.3, 2.75, 3.2, 3.7, 4.2, 4.75, 5.3 }, G = 8, R = 47, eteint = 4.1, fin = 5.7, sol = OR, force = 2.2 },
    palmier = { pre = "p", T = { .06, .14, .26, .42, .62, .86, 1.15, 1.5, 1.9, 2.35, 2.85, 3.35 }, G = 8, R = 50, eteint = 2.5, fin = 3.6, sol = OR, sol2 = VERT, quand = .8, force = 1.7 },
    coeur = { pre = "h", T = TH, G = 1.6, R = 38, eteint = 2.0, fin = 3.0, sol = ROSE, force = 1.7 },
    anneaux = { pre = "r", T = TH, G = 2, R = 44, eteint = 2.0, fin = 3.0, sol = VIOLET, sol2 = TURQ, quand = .9, force = 1.6 },
} :: any
local vivants = {} :: any -- tout ce qui bouge : une fonction par feu, rend false quand c'est fini
local function ajouter(f: any) table.insert(vivants, f) end
local function eclater(nom: string, x: number, y: number, z: number, ech: number, coul: any, cap: number, inc: number?)
    local B, t0, s = BOULE[nom], temps(), {} :: any local T, n = B.T, #B.T local pre = B.pre if nom == "pivoine" then pre ..= coul coul = TEINTES[coul] end
    local function chute(t: number): number return B.G * (t - (1 - math.exp(-1.1 * t)) / 1.1) end
    if ech > .7 then bruit("boum", x, y, z, math.min(1, .55 + .45 * ech)) else bruit("petit", x, y, z, .45 + .6 * ech) end
    ajouter(function(now: number): boolean
        local t = now - t0 if t > (if B.crep then 4.6 else B.fin) then rendre(s.p) rendre(s.c) return false end
        local k = 1 for j = 2, n do if t >= T[j] - (T[j] - T[j - 1]) * .5 then k = j end end
        local vie, r = 1 - doux((t - B.eteint) / (B.fin - B.eteint)), ray(t) * B.R * ech
        if vie > .01 then local p = au(s, "p", string.format("fa_%s%02d", pre, k - 1)) if not p then k = if k < n then k + 1 else k - 1 p = au(s, "p", string.format("fa_%s%02d", pre, k - 1)) end if p then local e = ray(math.max(t, .02)) / ray(T[k]) mettre(p, x, y, z - ech * (chute(t) - e * chute(T[k])), e * ech, cap, inc) end else rendre(s.p) s.p = nil end
        local ec = math.exp(-t * 14)
        lampe(x, y, z - ech * chute(t), BLANC, 110 * math.max(ech, .25), ((r * r * (26 + 30 * doux((t - 1) / 1.2)) + 900 * ech) * vie * (.93 + rnd() * .14)) * B.force + 260000 * ec * ech * ech)
        local c = coul or B.sol if B.sol2 and t > B.quand then c = B.sol2 end
        if ech > (if SOBRE then 1.1 else .3) then lampe(x, y, z - 10 * ech, c, 420 * ech, ((80000 * vie * (.35 + .65 * math.exp(-t * .9)) + 240000 * ec)) * ech * ech) end
        if B.crep and t > B.crep and t < 4.4 then
            if not s.crep then s.crep = true bruit("crepite", x, y, z, .8) end
            local p = au(s, "c", "fa_c" .. rnd(0, 3)) if p then mettre(p, x, y, z - 6, ech, rnd() * 360) end
            lampe(x, y, z - 6, BLANC, 110, 260000 * doux((t - 2.75) / .4) * (1 - doux((t - 3.7) / .7)) * (.4 + rnd() * .9))
        end
        return true
    end)
end
-- montee : o = { feu, haut, ech, coul, dx, dy, duree, queue, muet }
local function tirer(x: number, y: number, z: number, o: any)
    local t0, s, D, H = temps(), {} :: any, o.duree or 2.3, o.haut local ech, dx, dy = o.ech or 1, o.dx or rnd() * 6 - 3, o.dy or rnd() * 6 - 3
    local q, cq = o.queue or (if o.coul and ech < .6 then .35 else 1), if ech < .6 and o.coul then TEINTES[o.coul] else OR
    if ech > .7 then bruit("depart", x, y, z, 1) if not o.muet then bruit("monte", x, y, z + H * .4, .5) end else bruit("tube", x, y, z, .6, 40, 500) end
    ajouter(function(now: number): boolean
        local t = now - t0 if t >= D then rendre(s.m) if o.feu then eclater(o.feu, x + dx, y + dy, z + H, ech, o.coul, o.cap or 0, if o.inc then o.inc(x + dx, y + dy, z + H) else nil) end return false end
        local u = 1 - (1 - t / D) ^ 2.1 local v, X, Y, Z = 1 - t / D, x + dx * u, y + dy * u, z + H * u
        local p = au(s, "m", if cq == OR then "fa_m" .. rnd(0, 2) else "fa_e0") if p then mettre(p, X, Y, Z, q * (.35 + .85 * math.min(1, t * 3) * (.35 + .65 * v)), rnd() * 360) end
        lampe(X, Y, Z + .3 * q, cq, 60 * math.max(q, .3), 26000 * q * q * (.75 + rnd() * .5)) if t < .22 then lampe(x, y, z + 1.5, OR, 40, 30000 * q * math.min(1, q * 1.6) * (1 - t / .22)) end
        return true
    end)
end
-- fontaine : gerbe au sol
local function fontaine(x: number, y: number, z: number, duree: number, ech: number, coul: any?)
    local t0, s, son = temps(), {} :: any, 0
    ajouter(function(now: number): boolean
        local t = now - t0 if t > duree then rendre(s.p) return false end if t >= son then son += 3.6 bruit("gresille", x, y, z + 1, .75, 8, 90) end
        local f = ech * doux(t / .9) * (1 - .75 * doux((t - duree + 1.2) / 1.2)) f = math.max(f, .06)
        local p = au(s, "p", string.format("fa_f%02d", math.floor(t * 13) % 8)) if p then mettre(p, x, y, z + .28 + 1.7 * f - .3 * f, f, math.floor(t * 13 / 8) * 137) end
        lampe(x, y, z + .3 + 1.2 * f, coul or { 255, 205, 130 }, 9 * ech, 420 * f * f * (.8 + rnd() * .4)) lampe(x, y, z + 1.0 + f, OR, 26 * ech, 260 * f * (.8 + rnd() * .4)) return true
    end)
end
-- cierge : ou() rend le bout du baton
local function cierge(ou: any, duree: number, coul: any?)
    local t0, s, son = temps(), {} :: any, 0
    ajouter(function(now: number): boolean
        local t = now - t0 if t > duree then rendre(s.p) return false end local x, y, z = ou(t / duree) if not x then rendre(s.p) return false end
        if t >= son then son += 3.6 bruit("gresille", x, y, z, .35, 3, 30) end
        local p = au(s, "p", "fa_s" .. rnd(0, 1)) local e = .75 + rnd() * .35 if p then call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.h, x, y, z, false, false, false, 0.0) call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", p.h, rnd() * 360, rnd() * 360, rnd() * 360, 2, false) call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", p.h, e) voir(p, true) end
        lampe(x, y, z, coul or { 255, 214, 150 }, 7, 2.6 * (.75 + rnd() * .5)) return true
    end)
end
local function petards(x: number, y: number, z: number, n: number) -- chapelet : ca pete d'un bout a l'autre
    for i = 0, n - 1 do apres(i * .085 + rnd() * .05, function()
        local t0, s, px, py = temps(), {} :: any, x + rnd() * .3 - .15, y - .27 + .54 * i / n + rnd() * .1 bruit("petard", px, py, z, .55 + rnd() * .45, 15, 220)
        ajouter(function(now: number): boolean
            local t = now - t0 if t > .11 then rendre(s.p) return false end
            local p = au(s, "p", "fa_s" .. rnd(0, 1)) if p then mettre(p, px, py, z + .12, .6 + t * 9, rnd() * 360) end
            lampe(px, py, z + .15, BLANC, 22, 190 * (1 - t / .11)) return true
        end)
    end) end
end
local function chandelle(x: number, y: number, z: number, n: number) for i = 1, n do apres((i - 1) * 1.05, function() tirer(x, y, z + .6, { feu = "pivoine", haut = 24 + rnd() * 5, ech = .13, coul = (i - 1) % 6 + 1, duree = 1.15, dx = rnd() * 3 - 1.5, dy = rnd() * 3 - 1.5, queue = .16 }) end) end end
local function batterie(x: number, y: number, z: number, n: number, pas: number, cap: number?) -- en eventail
    for i = 1, n do apres((i - 1) * pas, function() local a = ((i - 1) % 5 - 2) if math.floor((i - 1) / 5) % 2 == 1 then a = -a end local c = math.rad(cap or 0) local co, si, b = math.cos(c), math.sin(c), rnd() * 4 - 2 tirer(x + a * .09 * co, y + a * .09 * si, z + .3, { feu = "pivoine", haut = 48 - 3 * math.abs(a), ech = .36, coul = (i * 5) % 6 + 1, duree = 1.35, dx = a * 11 * co - b * si, dy = a * 11 * si + b * co, queue = .32 }) end) end
end
-- grand final : { moment, feu, cote, hauteur, taille, couleur }
local FINAL = {
    { 0, "fontaines" }, { 2.2, "chrysantheme", 0, 100, 1 }, { 6.6, "pivoine", -48, 78, .75, 3 }, { 6.6, "pivoine", 48, 78, .75, 1 }, { 8.4, "pivoine", 0, 92, .85, 2 },
    { 10.2, "eventail", 0, 52, .42 }, { 12.6, "palmier", 0, 98, 1 }, { 15.4, "anneaux", -34, 92, .85 }, { 16.8, "pivoine", 42, 84, .75, 5 }, { 18.2, "fontaines" }, { 19, "coeur", 0, 96, 1.1 },
    { 21.4, "pivoine", -62, 70, .6, 6 }, { 21.4, "pivoine", 62, 70, .6, 4 }, { 23, "eventail", 0, 55, .45 }, { 25.75, "eventail", 0, 80, .5 }, { 26.3, "chrysantheme", 0, 104, 1.1 },
    { 30, "pivoine", -58, 82, .75, 1 }, { 30.35, "pivoine", -29, 92, .75, 2 }, { 30.7, "pivoine", 0, 100, .75, 3 }, { 31.05, "pivoine", 29, 92, .75, 5 }, { 31.4, "pivoine", 58, 82, .75, 4 },
    { 33.2, "fontaines" }, { 33.6, "palmier", -30, 92, .9 }, { 34.4, "anneaux", 34, 92, .9 }, { 35.6, "eventail", 0, 55, .45 }, { 37.2, "coeur", 0, 92, .8 }, { 38.5, "eventail", 0, 60, .5 }, { 39.4, "chrysantheme", 0, 112, 1 },
    { 41.3, "eventail", 0, 62, .55 }, { 42, "pivoine", 0, 88, .8, 6 }, { 43.6, "saule", -36, 104, 1.05 }, { 43.9, "saule", 36, 104, 1.05 }, { 44.4, "palmier", 0, 116, 1.1 }, { 44.8, "eventail", 0, 52, .45 },
} :: any
local function pieces_final() serie("a", 0, 17, 1) for i = 1, 6 do serie("b" .. i, 0, 11, 1) end serie("w", 0, 15, 2) serie("p", 0, 11, 1) serie("h", 0, 10, 1) serie("r", 0, 10, 1) serie("f", 0, 7, 3) vouloir("fa_e0", 6) for k = 0, 3 do vouloir("fa_c" .. k, 1) end for k = 0, 2 do vouloir("fa_m" .. k, 4) end end
-- un coeur se penche vers celui qui le regarde d'en bas
local function INCLINER(x: number, y: number, z: number): number return math.deg(math.atan2(z - OEIL[3], math.max(1, math.sqrt((x - OEIL[1]) ^ 2 + (y - OEIL[2]) ^ 2)))) * .85 end
local function grand_final(x: number, y: number, z: number, cap: number?)
    local c = math.rad(cap or 0) local co, si = math.cos(c), math.sin(c)
    for _, e in FINAL do apres(e[1], function()
        if e[2] == "fontaines" then for i = -1, 1 do fontaine(x + i * 26 * co, y + i * 26 * si, z, 7, 6) end
        elseif e[2] == "eventail" then for i = -2, 2 do tirer(x + i * 1.2 * co, y + i * 1.2 * si, z, { feu = "pivoine", haut = e[4] - 5 * math.abs(i), ech = e[5], coul = i + 3, duree = 1.6, dx = i * e[4] * .42 * co, dy = i * e[4] * .42 * si, queue = .5 }) end
        else tirer(x + e[3] * co, y + e[3] * si, z, { cap = cap, inc = if e[2] == "coeur" then INCLINER else nil, feu = e[2], haut = e[4], ech = e[5], coul = e[6], dx = 0, dy = 0, duree = if e[5] < .8 then 1.9 else 2.3, muet = e[1] > 28 }) end
    end) end
end
local function vivre()
    local now = temps()
    for i = #plus, 1, -1 do local r = plus[i] if r and now >= r.t then table.remove(plus, i) r.f() end end
    for i = #vivants, 1, -1 do local f = vivants[i] if f and not f(now) then table.remove(vivants, i) end end
end
-- ===== le jeu : boite, telecommande, cierge =====
Kiki.fiche = { rubrique = "feux", titre = function() return Kiki.T("Feux d'artifice", "Fireworks") end, image = "feux" }
local T = Kiki.T
local Pose = require("kiki_feux_pose")
local ok_ui, UI = pcall(function(): any return require("ui_kit") end)
local function noter(s: string) vise.log("feux: " .. s) end
local function h32(s: string): number local v = vise.joaat(s) return if v >= 2147483648 then v - 4294967296 else v end
local function image(): number vise.wait(0) return 0 end
local function un() vouloir("fa_m0", 1) vouloir("fa_m1", 1) vouloir("fa_m2", 1) end
local function toutes(n: number) for i = 1, 6 do serie("b" .. i, 0, 11, 1) end vouloir("fa_e0", n) end
-- duree : secondes de spectacle ; objet : ce qu'on porte
local P, CAP = { 0, 0, 0 }, 0 -- ou est le joueur
local FEUX = {
    { id = "final", fr = "LE GRAND FINAL", en = "THE GRAND FINALE", t = 1, objet = "boite", duree = 56, pieces = pieces_final, tir = function(b: any) b.cap = math.deg(math.atan2(P[1] - b.x, b.y - P[2])) grand_final(b.x, b.y, b.z + .4, b.cap) end, aide = { "50 secondes de spectacle, à voir de loin", "A 50 second show, best seen from far away" } },
    { id = "chrysantheme", fr = "Chrysanthème géant", en = "Giant chrysanthemum", t = 2, objet = "boite", duree = 8, pieces = function() serie("a", 0, 17, 1) for k = 0, 3 do vouloir("fa_c" .. k, 1) end un() end, tir = function(b: any) tirer(b.x, b.y, b.z + .4, { feu = "chrysantheme", haut = 100 }) end },
    { id = "saule", fr = "Saule pleureur", en = "Weeping willow", t = 2, objet = "boite", duree = 9, pieces = function() serie("w", 0, 15, 1) un() end, tir = function(b: any) tirer(b.x, b.y, b.z + .4, { feu = "saule", haut = 105 }) end },
    { id = "palmier", fr = "Palmier d'or", en = "Golden palm", t = 2, objet = "boite", duree = 7, pieces = function() serie("p", 0, 11, 1) un() end, tir = function(b: any) tirer(b.x, b.y, b.z + .4, { feu = "palmier", haut = 98 }) end },
    { id = "coeur", fr = "Le cœur", en = "The heart", t = 2, objet = "boite", duree = 6, pieces = function() serie("h", 0, 10, 1) un() end, tir = function(b: any) b.cap = math.deg(math.atan2(P[1] - b.x, b.y - P[2])) tirer(b.x, b.y, b.z + .4, { feu = "coeur", haut = 95, ech = 1.15, cap = b.cap, inc = INCLINER, dx = 0, dy = 0 }) end },
    { id = "anneaux", fr = "Les anneaux", en = "The rings", t = 2, objet = "boite", duree = 6, pieces = function() serie("r", 0, 10, 1) un() end, tir = function(b: any) tirer(b.x, b.y, b.z + .4, { feu = "anneaux", haut = 95, cap = b.cap }) end },
    { id = "pivoines", fr = "Trois pivoines", en = "Three peonies", t = 2, objet = "boite", duree = 8, pieces = function() serie("b1", 0, 11, 1) serie("b3", 0, 11, 1) serie("b5", 0, 11, 1) un() un() un() end, tir = function(b: any)
        for i, c in { 3, 5, 1 } do apres((i - 1) * .9, function() local a, d = math.rad(b.cap), (i - 2) * 40 tirer(b.x, b.y, b.z + .4, { feu = "pivoine", haut = 78 + (i % 2) * 6, ech = .85, coul = c, dx = d * math.cos(a), dy = d * math.sin(a) }) end) end
    end },
    { id = "batterie", fr = "Batterie de 24 tirs", en = "24 shot battery", t = 3, objet = "batterie", duree = 15, pieces = function() toutes(6) end, tir = function(b: any) b.cap = math.deg(math.atan2(P[1] - b.x, b.y - P[2])) batterie(b.x, b.y, b.z, 24, .45, b.cap) end },
    { id = "chandelle", fr = "Chandelle romaine", en = "Roman candle", t = 4, objet = "chandelle", seul = true, duree = 12, pieces = function() toutes(4) end, tir = function(b: any) chandelle(b.x, b.y, b.z, 8) end },
    { id = "fontaine", fr = "Fontaine d'étincelles", en = "Spark fountain", t = 4, objet = "fontaine", seul = true, duree = 13, pieces = function() serie("f", 0, 7, 1) end, tir = function(b: any) fontaine(b.x, b.y, b.z, 12, 1) end },
    { id = "petards", fr = "Chapelet de pétards", en = "Firecrackers", t = 4, objet = "petards", seul = true, duree = 5, pieces = function() vouloir("fa_s0", 3) vouloir("fa_s1", 3) end, tir = function(b: any) petards(b.x, b.y, b.z, 32) end },
} :: any
local TAILLES = { { "énorme", "huge" }, { "gros", "big" }, { "moyen", "medium" }, { "petit", "small" } }
local par = {} :: any for _, f in FEUX do par[f.id] = f end
local demandes, porte, boites, cierge_, geste, nuit = {} :: any, nil :: any, {} :: any, nil :: any, 0, false
local tele = nil :: any -- la telecommande
local mot, mot_t = "", 0
local fete, avec = nil :: any, true -- l'evenement en cours ; avec la musique ou non
pcall(function() avec = vise.storage.get("musique") ~= false end)
local function dire(fr: string, en: string, s: number?) mot, mot_t = T(fr, en), temps() + (s or 3.5) end

Kiki.lignes = function(): { any }
    local l = {} :: any
    table.insert(l, if fete then { id = "fete", ferme = true, texte = T("ARRÊTER L'ÉVÉNEMENT", "STOP THE EVENT") } else { id = "fete", ferme = true, texte = T("LANCER L'ÉVÉNEMENT", "START THE EVENT"), valeur = "2 min", aide = T("Des milliers de feux dans tout le ciel, rien à poser", "Thousands of fireworks all over the sky, nothing to place") })
    table.insert(l, { id = "musique", genre = "choix", texte = T("Musique de l'événement", "Event music"), valeur = if avec then T("Avec", "On") else T("Sans", "Off"), gris = fete ~= nil, aide = T("Gauche / droite : avec ou sans la musique", "Left / right: with or without music") })
    local reste = 0 for _, b in boites do if not b.lance then reste += 1 end end
    if reste > 0 or porte then table.insert(l, { id = "ranger", ferme = true, texte = T("Tout ranger", "Put everything away"), aide = T("Enlève les boîtes posées et la télécommande", "Removes the boxes and the remote") }) end
    for _, f in FEUX do table.insert(l, { id = f.id, ferme = true, texte = T(f.fr, f.en), valeur = T(TAILLES[f.t][1], TAILLES[f.t][2]), aide = if f.aide then T(f.aide[1], f.aide[2]) elseif f.seul then T("Pose-le au sol : la mèche s'allume toute seule", "Put it down: the fuse lights by itself") else T("Pose la boîte où tu veux, puis appuie sur la télécommande", "Place the box anywhere, then press the remote") }) end
    table.insert(l, { id = "cierge", ferme = true, texte = T("Cierge magique", "Sparkler"), valeur = T("en main", "in hand"), aide = T("Tu le tiens à la main, il brûle 40 secondes", "You hold it in your hand, it burns for 40 seconds") })
    table.insert(l, { id = "nuit", ferme = true, texte = T("Faire tomber la nuit", "Make it night"), aide = T("Les feux sont bien plus beaux la nuit", "Fireworks look much better at night") })
    return l
end
for _, f in FEUX do Kiki.agir[f.id] = function() demandes = { f.id } end end
Kiki.agir.fete = function() demandes = { "fete" } end
Kiki.agir.musique = function() if not fete then avec = not avec pcall(vise.storage.set, "musique", avec) end end
Kiki.agir.cierge = function() demandes = { "cierge" } end
Kiki.agir.ranger = function() demandes = { "ranger" } end
Kiki.agir.nuit = function() call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32->", 23, 0, 0) end

-- ===== le joueur =====
local moi, qui_os = nil :: any, "" 
local OS = { main_d = 0, main_g = 0, buste = 0 }
local function joueur(): boolean
    local ok, h = call("PLAYER::PLAYER_PED_ID", "->h") if not ok or type(h) ~= "string" or not vise.native.handle_valid(h) then moi = nil return false end
    local a, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true) local b, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h) if not a or not b or type(x) ~= "number" then return false end
    P, CAP = { x, y, z }, math.deg(math.atan2(-fx, fy))
    if h ~= moi or qui_os == "" then
        moi = h
        local function os_(i: number) local _, u, v, w = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, i) return { u or 0, v or 0, w or 0 } end
        local function loin(i: number, j: number) local u, v = os_(i), os_(j) return math.sqrt((u[1] - v[1]) ^ 2 + (u[2] - v[2]) ^ 2 + (u[3] - v[3]) ^ 2) end
        local c1, m1 = loin(38, 39), loin(39, 40)
        qui_os = if c1 > .3 and c1 < .5 and m1 > .3 and m1 < .5 then "lucia" else "jason" Pose.who = qui_os
        local I = Pose.INDEX[qui_os] OS = { main_d = I.hand_r, main_g = I.hand_l, buste = I.s7 }
    end
    return true
end
local function a_pied(): boolean
    local _, v = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", moi, true) local _, m = call("ENTITY::IS_ENTITY_DEAD", "h,b->b", moi, false) local _, n = call("PED::IS_PED_SWIMMING", "h->b", moi) local _, r = call("PED::IS_PED_RAGDOLL", "h->b", moi)
    return v ~= true and m ~= true and n ~= true and r ~= true
end
local ATT = "h,h,i32,v3,v3,b,b,b,b,i32->"
local function tenir(p: any, os_: number, x: number, y: number, z: number, a: number, b: number, c: number)
    if p.tenu == os_ then return end p.tenu = os_
    if p.ech ~= 1 then p.ech = 1 call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", p.h, 1.0) end
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATT, p.h, moi, os_, x, y, z, a, b, c, false, false, false, false, 2) voir(p, true)
end
local function lacher(p: any) if p and p.tenu then p.tenu = nil call("ENTITY::DETACH_ENTITY", "h,b,b->", p.h, true, false) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p.h, true) call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", p.h, false, false, false) end end
local function dispo(nom: string): boolean for _, p in STOCK[nom] or {} do if p.h and not p.pris then return true end end return false end
local function complet(): boolean if #attente > 0 then return false end for _, s in STOCK do for _, p in s do if not p.h and (p.refus or 0) < 4 then return false end end end return true end
local function sol(x: number, y: number, z: number): number?
    local bz, bn = buffer.create(4), buffer.create(16) local ok, oui = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, bz, bn) return if ok and oui == true then buffer.readf32(bz, 0) else nil
end

-- ===== les poses =====
local HAUT, SENS = { 0, 0, 0 }, 0
local PORTER = Pose.sym({ twist = 0, lean = .10, upper_l = { -.30, .12, -.95 }, fore_l = { -.02, .98, -.12 }, hand_l = { { .10, .95, -.25 }, { .95, 0, .25 } } })
local POSER = Pose.sym({ twist = 0, lean = -.80, upper_l = { -.20, .45, -.88 }, fore_l = { -.02, .55, -.85 }, hand_l = { { .10, .55, -.80 }, { .95, 0, .1 } } })
local TENIR = { upper_r = { .20, .12, -.97 }, fore_r = { -.10, .92, .15 }, hand_r = { { -.05, .98, .15 }, { -1, 0, 0 } } }
local POSER1 = { twist = 0, lean = -.80, upper_r = { .15, .50, -.85 }, fore_r = { 0, .55, -.85 }, hand_r = { { 0, .8, -.6 }, { -1, 0, 0 } } }
local REGARDER = { upper_r = { .26, .16, -.95 }, fore_r = { -.38, .80, .42 }, hand_r = { { -.30, .90, .25 }, { -.95, -.3, 0 } } }
local APPUYER = { upper_r = { .16, .62, -.76 }, fore_r = { -.12, .95, .25 }, hand_r = { { -.10, .97, .15 }, { -1, -.1, 0 } } }
local famille, voulue = "", nil :: any
local function poser(dt: number)
    local p, f = nil :: any, ""
    if porte and porte.p then
        local seul = porte.f.seul f = if seul then "un" else "deux" p = if porte.bas then (if seul then POSER1 else POSER) else (if seul then TENIR else PORTER)
    else
        if #boites > 0 and tele and tele.tenu then f = "tele" p = table.clone(if temps() < geste then APPUYER else REGARDER) end
        if cierge_ and cierge_.p then
            f ..= "c" p = p or {} local t = temps() local a, b = math.sin(t * 2.3), math.sin(t * 4.6)
            p.upper_l = { -.42 + .10 * a, .62, -.45 + .10 * b } p.fore_l = { -.20 + .38 * a, .55, .80 + .15 * b } p.hand_l = { { .1 + .2 * a, .92, .30 }, { .95, -.2, 0 } }
        end
    end
    if f == "" then p = nil end
    if f ~= famille and famille ~= "" and Pose.poids() > .02 then Pose.apply(moi, nil, dt) return end -- on repasse par la pose du jeu, sans a-coup
    famille = f if p or Pose.poids() > 0 then Pose.apply(moi, p, dt, if porte and porte.bas then 7 else 9) end
end

-- ===== prendre, poser, allumer =====
local function besoins(plus_: any): (any, number) -- toutes les pieces des boites posees et de celle qu'on prend
    COMPTE = {} local n = 0
    local function un_(f: any) f.pieces() vouloir("fa_o_" .. f.objet, 1) vouloir("fa_s0", 1) vouloir("fa_s1", 1) if not f.seul then COMPTE.fa_o_telecommande = 1 end end
    for _, b in boites do un_(b.f) end if porte then un_(porte.f) end if plus_ then un_(plus_) end if cierge_ or plus_ == nil then vouloir("fa_o_cierge", 1) vouloir("fa_s0", 1) vouloir("fa_s1", 1) end
    local c = COMPTE COMPTE = nil for _, k in c do n += k end return c, n
end
local function finir_cierge() if cierge_ then local p = cierge_.p cierge_ = nil if p then lacher(p) rendre(p) end end end
local function abandonner() if porte then if porte.p then lacher(porte.p) rendre(porte.p) end porte = nil end end
local couper_fete = function() end
local range_ = false -- un seul rangement a la fois : sinon la meme piece serait effacee deux fois
local function tout_ranger()
    if range_ then while range_ do vise.wait(50) end return end range_ = true
    couper_fete() fete = nil LIMITE = nil SOBRE = false VOL = 1 abandonner() finir_cierge() if tele then lacher(tele) rendre(tele) end for _, b in boites do rendre(b.p) end boites = {}
    vivants = {} plus = {} while #attente > 0 do charger(P[1], P[2], P[3] - 30) vise.wait(0) end local ok, e = pcall(ranger) range_ = false noter(if ok then "tout est range" else "rangement : " .. tostring(e))
end
-- ===== L'EVENEMENT : tout le ciel en fete pendant deux minutes, cale sur la musique =====
-- temps forts de la musique : { seconde, force }, et energie seconde par seconde (calcules a partir du morceau)
local COUPS = { { 4.25, 0.13 }, { 4.62, 0.17 }, { 4.81, 0.19 }, { 4.99, 0.29 }, { 5.34, 0.24 }, { 6.27, 0.29 }, { 6.46, 0.49 }, { 6.8, 0.31 }, { 7.01, 0.14 }, { 7.17, 0.6 }, { 7.73, 0.34 }, { 7.92, 0.58 }, { 8.27, 0.51 }, { 8.64, 0.17 }, { 9.08, 0.2 }, { 9.38, 0.79 }, { 9.73, 0.4 }, { 10.1, 0.9 }, { 10.29, 0.2 }, { 10.45, 0.33 }, { 10.66, 0.51 }, { 10.84, 0.46 }, { 11.19, 0.35 }, { 11.38, 0.18 }, { 11.56, 0.77 }, { 11.94, 0.37 }, { 12.12, 0.53 }, { 12.31, 0.43 }, { 12.65, 0.78 }, { 12.86, 0.19 }, { 13.03, 0.82 }, { 13.21, 0.28 }, { 13.4, 0.28 }, { 13.58, 0.63 }, { 13.77, 0.5 }, { 13.96, 0.32 }, { 14.12, 0.55 }, { 14.49, 0.43 }, { 14.86, 0.22 }, { 15.05, 0.39 }, { 15.23, 0.53 }, { 15.6, 0.68 }, { 15.95, 0.6 }, { 16.23, 0.39 }, { 16.51, 0.6 }, { 16.7, 0.64 }, { 17.07, 0.21 }, { 17.23, 0.25 }, { 17.41, 0.4 }, { 17.69, 0.46 }, { 17.97, 0.71 }, { 18.16, 0.72 }, { 18.69, 0.23 }, { 18.88, 0.5 }, { 19.16, 0.45 }, { 19.44, 0.6 }, { 19.62, 0.67 }, { 19.99, 0.46 }, { 20.34, 0.2 }, { 20.71, 1 }, { 21.04, 0.69 }, { 21.27, 0.35 }, { 21.46, 0.21 }, { 21.62, 0.24 }, { 21.8, 0.63 }, { 22.55, 0.65 }, { 23.29, 0.18 }, { 23.45, 0.49 }, { 23.64, 0.65 }, { 23.82, 0.18 }, { 24.01, 0.76 }, { 24.2, 0.3 }, { 24.54, 0.88 }, { 24.73, 0.4 }, { 25.47, 0.79 }, { 26.38, 0.33 }, { 26.56, 1 }, { 26.75, 1 }, { 26.94, 0.75 }, { 27.12, 1 }, { 27.49, 0.97 }, { 27.65, 0.42 }, { 28.4, 0.7 }, { 29.49, 0.85 }, { 29.86, 1 }, { 30.42, 0.91 }, { 30.58, 0.67 }, { 31.32, 0.68 }, { 31.7, 0.18 }, { 32.04, 0.49 }, { 32.23, 0.51 }, { 32.42, 0.75 }, { 32.79, 0.86 }, { 32.97, 1 }, { 33.16, 0.32 }, { 33.34, 0.73 }, { 33.51, 0.42 }, { 33.85, 0.13 }, { 34.25, 0.5 }, { 35.18, 0.53 }, { 35.34, 0.67 }, { 35.53, 0.19 }, { 35.71, 0.64 }, { 35.9, 0.31 }, { 36.27, 1 }, { 36.43, 0.31 }, { 37.18, 0.64 }, { 38.1, 0.52 }, { 38.27, 0.83 }, { 38.45, 1 }, { 38.64, 0.66 }, { 38.82, 1 }, { 39.2, 1 }, { 39.36, 0.29 }, { 40.1, 0.64 }, { 41.19, 0.59 }, { 41.56, 0.96 }, { 41.94, 0.16 }, { 42.12, 0.94 }, { 42.28, 0.28 }, { 43.03, 0.93 }, { 43.4, 0.94 }, { 43.77, 0.5 }, { 43.96, 0.3 }, { 44.14, 0.2 }, { 44.3, 0.21 }, { 44.51, 0.68 }, { 44.68, 0.93 }, { 45.05, 0.65 }, { 48.16, 0.17 }, { 48.88, 0.37 }, { 50.34, 0.55 }, { 51.08, 0.2 }, { 51.53, 0.13 }, { 51.8, 0.6 }, { 52.48, 0.55 }, { 53.27, 0.81 }, { 54.01, 0.29 }, { 54.75, 0.3 }, { 56.19, 0.52 }, { 56.94, 0.23 }, { 57.28, 0.17 }, { 57.66, 0.59 }, { 57.84, 0.15 }, { 58.03, 0.17 }, { 58.4, 0.28 }, { 58.58, 0.31 }, { 59.12, 0.72 }, { 59.49, 0.22 }, { 59.68, 0.22 }, { 59.86, 0.43 }, { 60.19, 0.17 }, { 60.58, 0.6 }, { 60.95, 0.23 }, { 61.32, 0.39 }, { 62.04, 0.55 }, { 62.42, 0.26 }, { 62.79, 0.42 }, { 63.16, 0.34 }, { 63.51, 0.74 }, { 63.88, 0.17 }, { 64.25, 0.45 }, { 64.97, 0.84 }, { 65.34, 0.21 }, { 65.71, 0.5 }, { 65.88, 0.17 }, { 66.08, 0.29 }, { 66.46, 0.63 }, { 66.8, 0.21 }, { 67.18, 0.43 }, { 67.57, 0.14 }, { 67.73, 0.22 }, { 67.9, 0.68 }, { 68.27, 0.28 }, { 68.64, 0.47 }, { 69.03, 0.16 }, { 69.38, 0.62 }, { 69.73, 0.19 }, { 70.1, 0.48 }, { 70.84, 0.74 }, { 71.19, 0.55 }, { 71.38, 0.26 }, { 71.56, 0.97 }, { 71.91, 0.27 }, { 72.12, 0.21 }, { 72.28, 0.26 }, { 72.52, 0.19 }, { 73.14, 0.36 }, { 73.49, 0.32 }, { 73.7, 0.42 }, { 74.14, 0.34 }, { 74.33, 0.28 }, { 74.49, 0.35 }, { 74.7, 0.77 }, { 74.86, 0.2 }, { 75.05, 0.61 }, { 75.23, 0.36 }, { 75.44, 0.15 }, { 75.6, 0.67 }, { 75.81, 0.24 }, { 76.07, 0.33 }, { 76.35, 0.34 }, { 76.7, 0.34 }, { 77.02, 0.47 }, { 77.42, 0.25 }, { 77.79, 0.29 }, { 77.97, 0.47 }, { 78.16, 0.38 }, { 78.53, 0.23 }, { 79.44, 0.22 }, { 79.62, 0.47 }, { 79.97, 0.27 }, { 80.18, 0.17 }, { 80.34, 0.45 }, { 80.9, 0.49 }, { 81.08, 0.42 }, { 81.43, 0.4 }, { 81.8, 0.14 }, { 82.27, 0.19 }, { 82.55, 0.69 }, { 82.9, 0.26 }, { 83.27, 0.86 }, { 83.45, 0.2 }, { 83.64, 0.27 }, { 83.82, 0.78 }, { 84.01, 0.57 }, { 84.22, 0.23 }, { 84.38, 0.49 }, { 84.73, 0.67 }, { 85.1, 0.27 }, { 85.29, 0.68 }, { 85.47, 0.63 }, { 85.82, 0.82 }, { 86.03, 0.23 }, { 86.19, 0.5 }, { 86.38, 0.31 }, { 86.56, 0.2 }, { 86.75, 0.84 }, { 86.94, 0.56 }, { 87.12, 0.26 }, { 87.31, 0.52 }, { 87.79, 0.28 }, { 88, 0.22 }, { 88.21, 0.47 }, { 88.4, 0.72 }, { 88.77, 0.97 }, { 89.12, 0.47 }, { 89.28, 0.2 }, { 89.49, 0.31 }, { 89.68, 0.69 }, { 89.86, 0.65 }, { 90.23, 0.71 }, { 90.58, 0.23 }, { 90.95, 0.23 }, { 91.14, 0.88 }, { 91.32, 0.63 }, { 91.7, 0.9 }, { 92.04, 0.48 }, { 92.42, 0.25 }, { 92.6, 0.83 }, { 92.79, 0.6 }, { 93.16, 1 }, { 93.53, 0.48 }, { 93.9, 0.3 }, { 94.06, 0.7 }, { 94.62, 0.69 }, { 94.78, 0.14 }, { 94.99, 0.3 }, { 95.36, 0.14 }, { 95.53, 0.88 }, { 95.71, 0.76 }, { 96.08, 0.86 }, { 96.46, 0.38 }, { 96.62, 0.37 }, { 96.83, 0.23 }, { 96.99, 0.72 }, { 97.18, 0.72 }, { 97.36, 0.79 }, { 97.55, 0.23 }, { 97.73, 0.61 }, { 97.92, 0.62 }, { 98.29, 0.21 }, { 98.45, 0.86 }, { 98.64, 0.62 }, { 99.01, 1 }, { 99.38, 0.42 }, { 99.54, 0.3 }, { 99.75, 0.34 }, { 99.92, 0.69 }, { 100.1, 0.58 }, { 100.29, 0.8 }, { 100.47, 0.29 }, { 100.66, 0.98 }, { 100.84, 0.53 }, { 101.22, 0.19 }, { 101.38, 0.55 }, { 101.56, 0.73 }, { 101.94, 0.35 }, { 102.12, 0.48 }, { 102.31, 0.51 }, { 102.49, 0.14 }, { 102.68, 0.36 }, { 102.84, 0.55 }, { 103.03, 0.67 }, { 103.31, 0.4 }, { 103.58, 0.44 }, { 103.77, 0.38 }, { 104.14, 0.2 }, { 104.3, 0.41 }, { 104.49, 0.42 }, { 104.86, 0.54 }, { 105.05, 0.19 }, { 105.23, 0.49 }, { 105.42, 0.28 }, { 105.6, 0.46 }, { 105.77, 0.33 }, { 106.32, 0.29 }, { 106.51, 0.46 }, { 108.51, 1 }, { 108.88, 1 }, { 109.06, 0.63 }, { 109.25, 1 }, { 109.44, 0.24 }, { 109.62, 0.61 }, { 110.39, 0.38 }, { 111.11, 0.14 }, { 111.27, 0.85 }, { 111.43, 0.2 }, { 111.64, 0.16 }, { 111.8, 0.53 }, { 111.99, 0.19 }, { 112.36, 1 }, { 112.55, 0.16 }, { 112.73, 0.16 }, { 113.29, 0.43 }, { 113.52, 0.14 }, { 114.2, 0.88 }, { 114.38, 0.15 }, { 114.57, 0.29 }, { 114.73, 0.47 }, { 114.92, 1 }, { 115.29, 1 }, { 115.47, 0.17 }, { 116.22, 0.46 }, { 117.28, 0.25 }, { 117.68, 0.61 }, { 118.03, 0.21 }, { 118.21, 0.79 }, { 118.4, 0.46 }, { 119.14, 0.25 }, { 119.49, 0.2 }, { 119.86, 0.19 } } :: any
local ENERGIE = { 0.00, 0.00, 0.00, 0.00, 0.00, 0.20, 0.32, 0.40, 0.46, 0.54, 0.60, 0.53, 0.53, 0.60, 0.53, 0.56, 0.64, 0.56, 0.53, 0.60, 0.52, 0.75, 0.93, 0.92, 0.92, 0.88, 0.93, 1.00, 0.98, 1.00, 1.00, 0.99, 1.00, 1.00, 0.94, 0.90, 0.91, 0.89, 0.96, 1.00, 0.98, 1.00, 1.00, 1.00, 1.00, 0.72, 0.00, 0.05, 0.22, 0.13, 0.04, 0.13, 0.06, 0.12, 0.25, 0.17, 0.05, 0.10, 0.10, 0.32, 0.57, 0.58, 0.51, 0.59, 0.57, 0.53, 0.59, 0.57, 0.60, 0.57, 0.53, 0.58, 0.54, 0.43, 0.49, 0.54, 0.46, 0.44, 0.44, 0.36, 0.33, 0.42, 0.53, 0.55, 0.51, 0.48, 0.51, 0.50, 0.53, 0.58, 0.52, 0.50, 0.55, 0.49, 0.38, 0.44, 0.41, 0.37, 0.45, 0.42, 0.42, 0.49, 0.44, 0.56, 0.69, 0.67, 0.49, 0.01, 0.00, 0.78, 0.95, 0.90, 0.92, 0.90, 0.94, 1.00, 0.99, 0.89, 0.66, 0.00, 0.00, 0.00 }

local DUREE_FETE = 131
local function pieces_fete()
    serie("a", 0, 17, 1) for i = 1, 8 do serie("b" .. i, 0, 11, 1) end serie("w", 0, 15, 1) serie("p", 0, 11, 1) serie("h", 0, 10, 1) serie("r", 0, 10, 1) serie("n", 0, 35, 1) for k = 0, 3 do vouloir("fa_c" .. k, 1) end for k = 0, 2 do vouloir("fa_m" .. k, 4) end
end
-- { feu, couleur, temps mini entre deux, poids en fete, poids au calme }
local GENRES = { { "chrysantheme", nil, .45, 2, 1 }, { "saule", nil, .65, 1, 4 }, { "palmier", nil, .6, 1.3, 3 }, { "coeur", nil, .6, .9, 2 }, { "anneaux", nil, .6, 1, 1 } } :: any
for i = 1, 8 do table.insert(GENRES, { "pivoine", i, .45, 1.6, .5 }) end
local function devant(d: number) return OEIL[1] - math.sin(OEIL[4] or 0) * d, OEIL[2] + math.cos(OEIL[4] or 0) * d, OEIL[3] end
local function couper(f: any) for _, id in { f.zik, f.fond } do pcall(vise.audio.stop, id) end f.zik, f.fond = nil, nil end
local function musique(f: any) -- la musique ne se reprend pas au milieu : elle part avec l'evenement
    local x, y, z = devant(3) local ok, id = pcall(vise.audio.play_at, SON .. "musique.opus", x, y, z, { volume = 1.0, near = 400, far = 900 }) f.zik = if ok then id else nil
end
local function gerber(f: any, quand: number, force: number, e: number, gros: boolean?)
    local L, tot = {}, 0 for _, g in GENRES do if quand - (g.vu or -9) >= g[3] then local p = if e < .25 then g[5] else g[4] table.insert(L, g) tot += p end end if #L == 0 then return end
    local r, g = rnd() * tot, L[1] for _, q in L do r -= if e < .25 then q[5] else q[4] if r <= 0 then g = q break end end g.vu = quand
    local a = if rnd() < .62 then (OEIL[4] or 0) + (rnd() - .5) * 1.9 else rnd() * 6.283 local d = if rnd() < .45 then 95 + rnd() * 90 else 190 + rnd() * 190 local ech = (if gros then 1.2 elseif e < .25 then .95 + rnd() * .3 else .62 + rnd() * .5) * (if d > 190 then 1 + (d - 190) / 260 else 1) -- de pres au-dessus de la tete, et au loin sur l'horizon
    local x, y, z, H = P[1] - math.sin(a) * d, P[2] + math.cos(a) * d, P[3] - 1, 70 + rnd() * 75 + (if gros then 15 else 0) local cap = math.deg(math.atan2(P[1] - x, y - P[2])) local inc = if g[1] == "coeur" then INCLINER else nil
    local dans = quand - (temps() - f.t0) f.nombre += 1
    if dans > 1.2 and f.montent < 4 and rnd() < .5 then f.montent += 1 apres(dans, function() f.montent -= 1 end) tirer(x, y, z, { feu = g[1], coul = g[2], haut = H, ech = ech, dx = rnd() * 16 - 8, dy = rnd() * 16 - 8, duree = dans, muet = rnd() < .6, cap = cap, inc = inc })
    else apres(math.max(0, dans), function() if fete == f then eclater(g[1], x, y, z + H, ech, g[2], cap, if inc then inc(x, y, z + H) else nil) end end) end
end
local function champs(f: any, i: number) -- des dizaines de petits feux a la fois, par nuages de 24
    local c = {} :: any local dec = (i - 1) * 1.44
    ajouter(function(now: number): boolean
        if fete ~= f then rendre(c.p) return false end local t = now - f.t0 local n = math.floor((t + dec) / 8.64)
        if n ~= c.n then c.n = n local e = ENERGIE[math.floor(t + 2) + 1] or 0 if t > 112 then e = 1 end c.oui = t > 1.5 and t < 125.5 and i <= math.floor(e * 6 + (if t > 6 then 1.2 else .3)) if c.oui then f.nombre += 72 end
            local a, d = i * 2.4 + n * 1.7 + rnd() * .6, (if i % 3 == 0 then 260 else 150) + rnd() * 80 if i % 2 == 1 then a = (OEIL[4] or 0) + (rnd() - .5) * 1.6 end c.x, c.y, c.z, c.e, c.cap = P[1] - math.sin(a) * d, P[2] + math.cos(a) * d, P[3] + 95 + rnd() * 50, .9 + rnd() * .5, rnd() * 360 end
        if not c.oui then rendre(c.p) c.p = nil return true end
        local u = (t + dec) % 8.64 local v = math.min(1, u / .6, (8.64 - u) / .9) if t > 124 then v *= math.max(0, 1 - (t - 124) / 3) end
        local p = au(c, "p", string.format("fa_n%02d", (math.floor(now * 12.5) + (i - 1) * 6) % 36)) if p and v > .04 then mettre(p, c.x, c.y, c.z, c.e, c.cap) lampe(c.x, c.y, c.z, BLANC, 105 * c.e, 190000 * c.e * c.e * v) elseif p then voir(p, false) end return true
    end)
end
local function vague(f: any, n: number)
    local face, k = OEIL[4] or 0, #GENRES
    for j, g in GENRES do
        local u = (j * 5 % k) / (k - 1) * 2 - 1 if n == 2 then u = -u end local a = face - u * .85 + (rnd() - .5) * .06
        local d, H, ech = 170 + rnd() * 50, 62 + (j * 7 % k) / k * 85 + n * 6, 1.15 + n * .12 + rnd() * .15
        apres((n - 1) * .02 + math.abs(u) * .55 + rnd() * .12, function() if fete ~= f then return end f.nombre += 1
            local x, y, z = P[1] - math.sin(a) * d, P[2] + math.cos(a) * d, P[3] - 1 local cap = math.deg(math.atan2(P[1] - x, y - P[2]))
            eclater(g[1], x, y, z + H, ech, g[2], cap, if g[1] == "coeur" then INCLINER(x, y, z + H) else nil) end)
    end
end
local function chef(f: any) -- le chef d'orchestre
    local i = 1 local VAGUES = { 118.6, 120.9, 123.2 } -- le bouquet final : trois vagues qui ouvrent tout l'horizon
    ajouter(function(now: number): boolean
        if fete ~= f then return false end local t = now - f.t0
        while COUPS[i] and COUPS[i][1] - 1.6 <= t and COUPS[i][1] < 118.2 do
            local s, q = COUPS[i][1], COUPS[i][2] i += 1 local e = ENERGIE[math.floor(s) + 1] or 0
            if e < .25 then if q > .35 then gerber(f, s, q, e) end else gerber(f, s, q, e) if q > .55 and e > .4 then gerber(f, s + .02, q, e) end if q > .4 and e > .8 then gerber(f, s + .05, q, e, rnd() < .3) end end
        end
        while VAGUES[1] and VAGUES[1] - .1 <= t do table.remove(VAGUES, 1) vague(f, 3 - #VAGUES) end
        local x, y, z = devant(3) if f.zik then pcall(vise.audio.move, f.zik, x, y, z) end if f.fond then pcall(vise.audio.move, f.fond, x, y, z) end
        if t > DUREE_FETE then noter(string.format("evenement fini : %d feux, %.0f images par seconde, manque %d", f.nombre, f.img / t, manque)) couper(f) fete = nil return false end f.img += 1 return true
    end)
end
-- un chapitre de l'Invasion occupe deja presque toutes les pieces que le jeu accepte
local function chapitre_en_cours(): boolean
    local x: any = (vise :: any).exports if type(x) ~= "table" then return false end
    for _, n in x.list() do if string.match(n, "^kiki%.[%w_]+%.fiche$") and n ~= "kiki.feux.fiche" then local ok, f = pcall(x.call, n, Kiki.langue) if ok and type(f) == "table" and f.rubrique == "chapitres" and f.etat ~= "rien" then return true end end end return false
end
local function lancer_fete()
    if chapitre_en_cours() then dire("Termine d'abord le chapitre de l'Invasion", "Finish the Invasion chapter first", 5) return end
    dire("Le ciel se prépare…", "Getting the sky ready…", 20) pieces_fete() manque = 0
    for _ = 1, 1500 do if complet() then break end charger(P[1], P[2], P[3] - 30) vise.wait(0) end
    local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32") if ok and type(h) == "number" and h >= 6 and h < 21 then call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32->", 22, 0, 0) end
    for _, g in GENRES do g.vu = nil end LIMITE = if avec then 3 else 5 SOBRE = true VOL = if avec then .6 else 1
    local f = { t0 = temps(), nombre = 0, montent = 0, img = 0 } :: any fete = f if avec then musique(f) f.t0 = temps() - .1 end
    local x, y, z = devant(3) local ok2, id = pcall(vise.audio.play_at, SON .. "ciel.opus", x, y, z, { volume = if avec then .35 else .9, near = 400, far = 900 }) f.fond = if ok2 then id else nil
    for i = 1, 6 do champs(f, i) end chef(f) dire("Lève les yeux !", "Look up!", 5) noter("evenement lance, " .. total .. " pieces, musique " .. tostring(f.zik ~= nil))
end

couper_fete = function() if fete then couper(fete) end end
local function choisir(id: string)
    if id == "ranger" then tout_ranger() return end
    if id == "fete" then local en_cours = fete ~= nil tout_ranger() if en_cours then dire("Événement arrêté", "Event stopped", 2) else lancer_fete() end return end
    if fete and id ~= "cierge" then dire("Arrête d'abord l'événement dans le menu", "Stop the event in the menu first") return end
    if not a_pied() then dire("Descends d'abord, il faut être à pied", "Get out first, you must be on foot") return end
    if id == "cierge" then
        if porte then dire("Pose d'abord ce que tu portes", "Put down what you are carrying first") return end finir_cierge() cierge_ = { fin = nil } local c = besoins(nil) vouloir("fa_o_cierge", c.fa_o_cierge) vouloir("fa_s0", c.fa_s0) vouloir("fa_s1", c.fa_s1) return
    end
    if chapitre_en_cours() then dire("Termine d'abord le chapitre de l'Invasion", "Finish the Invasion chapter first", 5) return end
    local f = par[id] abandonner() finir_cierge()
    local c, n = besoins(f) if n > 240 then dire("Il y en a déjà beaucoup : lance d'abord ceux-là", "That is a lot already: launch these first", 5) return end
    porte = { f = f, t = temps(), c = c } vouloir("fa_o_" .. f.objet, c["fa_o_" .. f.objet]) if not f.seul then vouloir("fa_o_telecommande", 1) end
    call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", moi, vise.joaat("WEAPON_UNARMED"), true, 0, false, false, 0) noter("pris " .. id .. ", " .. n .. " pieces")
end
-- fumee du jeu, au depart
local CORE, fumees = h32("core"), {} :: any
local function fumee(x: number, y: number, z: number, taille: number, duree: number)
    call("STREAMING::REQUEST_NAMED_PTFX_ASSET", "i32->", CORE) call("GRAPHICS::USE_PARTICLE_FX_ASSET", "i32->", CORE)
    local ok, id = call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD", "i32,v3,v3,f32,b,b,b,b,i32->i32", h32("ent_amb_steam_jet"), x, y, z, 0.0, 0.0, 0.0, taille, false, false, false, false, 0) if ok and type(id) == "number" and id > 0 then table.insert(fumees, { id = id, fin = temps() + duree }) end
end
-- les passants s'arretent et regardent
local function autour(): { string }
    local L, out = {}, buffer.create(16) if not call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", moi, out, -1) then return L end
    local ad = buffer.readu32(out, 4) * 4294967296 + buffer.readu32(out, 0) if ad == 0 then return L end local tete = vise.memory.read(ad, 0x28) if not tete then return L end
    local n = math.min(buffer.readu32(tete, 8), 64) if n == 0 then return L end local d = vise.memory.read(ad + 0x28, n * 16) if not d then return L end
    for i = 0, n - 1 do local h = buffer.readstring(d, i * 16, 16) if h ~= moi and vise.native.handle_valid(h) then table.insert(L, h) end end return L
end
local function badauds(b: any)
    local n = 0 for _, h in autour() do
        if n >= 12 then break end
        local _, hu = call("PED::IS_PED_HUMAN", "h->b", h) local _, v = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, true) local _, m = call("ENTITY::IS_ENTITY_DEAD", "h,b->b", h, false) local _, s = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h) local ok, x, y = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if ok and hu == true and v == false and m == false and s == false and (x - b.x) ^ 2 + (y - b.y) ^ 2 < 90 ^ 2 then n += 1 call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, b.p.h, math.floor(b.f.duree * 1000) + 3000, 0.0, 0.0, 0.0) end
    end
    noter(n .. " passants regardent")
end
local function allumer(b: any, retard: number)
    b.lance = true
    apres(retard, function()
        local t = 2.6 local o = b.f.objet local haut = if o == "chandelle" then .62 elseif o == "fontaine" then .30 elseif o == "petards" then .02 elseif o == "batterie" then .315 else .40
        local a = math.rad(b.cap) local lx, ly = if o == "boite" then .27 else 0, if o == "boite" then -.21 elseif o == "petards" then -.36 else 0
        cierge(function(u: number) local k = .10 * (1 - u) return b.x + lx * math.cos(a) - ly * math.sin(a), b.y + lx * math.sin(a) + ly * math.cos(a), b.z + haut - .04 + k end, t)
        apres(t, function() b.fini = temps() + b.f.duree if not b.f.seul then fumee(b.x, b.y, b.z + haut, 1.2, 1.6) end b.f.tir(b) noter("feu " .. b.f.id) end) apres(t * .5, function() badauds(b) end)
    end)
end
local function deposer() -- le personnage se penche, pose, se redresse
    local f, d = porte.f, if porte.f.seul then .75 else .85 local a = math.rad(CAP) local x, y = P[1] - math.sin(a) * d, P[2] + math.cos(a) * d
    local z = sol(x, y, P[3] + .3) if not z or math.abs(z - (P[3] - 1)) > 1.2 then z = P[3] - 1 end -- on pose ou on veut ; sans sol trouve, a hauteur des pieds
    porte.bas = true vise.wait(430) if not porte then return end
    local p = porte.p lacher(p) mettre(p, x, y, z, 1, CAP) local b = { f = f, p = p, x = x, y = y, z = z, cap = CAP } table.insert(boites, b) porte = nil
    for n, k in besoins(nil) do if n ~= "fa_o_cierge" then vouloir(n, k) end end noter("pose " .. f.id)
    if f.seul then dire("Recule !", "Step back!", 3) b.auto = true end
end
local function declencher()
    if not complet() then dire("Encore un instant, je prépare le feu", "One moment, getting it ready", 2) return end
    geste = temps() + .7 local i = 0 for _, b in boites do if not b.lance then allumer(b, .35 + i * 1.6) i += 1 end end noter("telecommande : " .. i .. " boites")
end

-- ===== l'ecran =====
-- Certaines lettres (e, o, i, u, a avec accent circonflexe, majuscules accentuees, guillemets) manquent dans la police du jeu.
-- Les demander fait refabriquer la police en pleine partie, et le jeu peut planter : on ecrit la lettre simple et on pose l'accent nous-memes.
local LETTRES: { [string]: string } = {
    ["À"] = "A", ["Â"] = "A^", ["Ä"] = "A", ["Ç"] = "C", ["É"] = "E", ["È"] = "E", ["Ê"] = "E^", ["Ë"] = "E", ["Î"] = "I^", ["Ï"] = "I",
    ["Ô"] = "O^", ["Ö"] = "O", ["Ù"] = "U", ["Û"] = "U^", ["Ü"] = "U", ["â"] = "a^", ["ê"] = "e^", ["ë"] = "e", ["î"] = "i^", ["ï"] = "i",
    ["ô"] = "o^", ["ù"] = "u", ["û"] = "u^", ["Œ"] = "OE", ["œ"] = "oe", ["«"] = '"', ["»"] = '"',
}
local function ecrire(D: any, s: string, x: number, y: number, o: any)
    local sur, chapeaux = "", {}
    for c in string.gmatch(s, "[\0-\127\194-\244][\128-\191]*") do
        local r = if #c == 1 or D.text_ready(c) then c else (LETTRES[c] or "?")
        if #r == 2 and string.sub(r, 2) == "^" then
            r = string.sub(r, 1, 1)
            table.insert(chapeaux, { sur, r })
        end
        sur ..= r
    end
    D.text(sur, x, y, o)
    if #chapeaux > 0 then
        local px = o.size
        local w = D.measure(sur, px, o.bold)
        local x0 = if o.align == "center" then x - w / 2 elseif o.align == "right" then x - w else x
        for _, q in chapeaux do
            local haut = string.upper(q[2]) == q[2]
            local cx = x0 + D.measure(q[1], px, o.bold) + D.measure(q[2], px, o.bold) / 2
            D.text("^", cx, y + px * (if haut then -0.2 else 0.02), { size = px * 0.8, bold = o.bold, align = "center", color = o.color })
        end
    end
end

local NOMS = { [0x2D] = "INSER", [0x2E] = "SUPPR", [0x24] = "DEBUT", [0x23] = "FIN", [0x21] = "PAGE HAUT", [0x22] = "PAGE BAS" } :: any
for k = 0, 9 do NOMS[0x30 + k], NOMS[0x60 + k] = tostring(k), "NUM " .. k end for k = 0x41, 0x5A do NOMS[k] = string.char(k) end for k = 1, 12 do NOMS[0x6F + k] = "F" .. k end
local function a_lancer(): any -- une boite attend ; rend aussi la distance de la plus proche
    local m, r for _, b in boites do if not b.lance and not b.f.seul then local d = math.sqrt((P[1] - b.x) ^ 2 + (P[2] - b.y) ^ 2) if not m or d < m then m, r = d, b end end end return m, r
end
if ok_ui then
    local D = UI.draw local vu = 0
    UI.hud(function(dt: number)
        local s, c, gros = "", { 255, 255, 255 }, 30 local k = NOMS[Kiki.vk("action")] or "?"
        if not Kiki.ouvert and moi then
            if temps() < mot_t then s, c = mot, { 255, 214, 120 }
            elseif porte and porte.p and not porte.bas then s = T("Touche " .. k .. " : poser ici", "Key " .. k .. ": place it here")
            elseif tele and tele.tenu and temps() > geste then
                local d, b = a_lancer() if b then
                    c = { 130, 255, 140 } s = T("Touche " .. k .. " : LANCER !", "Key " .. k .. ": LAUNCH!") if d < 15 then s ..= T("  (de loin, c'est encore plus beau)", "  (even better from far away)") end
                end
            end
        end
        vu = math.clamp(vu + (if s ~= "" then dt else -dt) * 6, 0, 1) if s == "" then return end
        local x, y = D.width() / 2, D.height() * .77 ecrire(D, s, x + 2, y + 2, { size = gros, bold = true, align = "center", color = { 0, 0, 0, .75 * vu } }) ecrire(D, s, x, y, { size = gros, bold = true, align = "center", color = { c[1], c[2], c[3], vu } })
    end)
end

-- ===== a chaque image =====
local BLOQUES = {} for _, n in { "INPUT_SPRINT", "INPUT_JUMP", "INPUT_ATTACK", "INPUT_ATTACK2", "INPUT_AIM", "INPUT_MELEE_ATTACK_LIGHT", "INPUT_MELEE_ATTACK_HEAVY", "INPUT_MELEE_ATTACK_ALTERNATE", "INPUT_COVER", "INPUT_DUCK", "INPUT_ENTER", "INPUT_SELECT_WEAPON" } do table.insert(BLOQUES, vise.joaat(n)) end
local CONTEXTE = vise.joaat("INPUT_CONTEXT")
local panne, controle = false, 0
vise.on_tick(function(dt: number)
    Kiki.vivre(dt) if not vise.native.available() then return end
    local actif = fete or porte or cierge_ or #boites > 0 or #vivants > 0 or #plus > 0 or Pose.poids() > 0 or #fumees > 0 if not actif then if ok_ui then pcall(UI.tick, dt) end return end
    local ok, e = pcall(function()
        if not joueur() then return end
        local _, x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3") local _, _, _, c = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", 2) if type(x) == "number" and type(c) == "number" then OEIL = { x, y, z, c } pcall(vise.audio.listener, x, y, z, c) end
        if temps() > controle and not range_ then controle = temps() + .5 -- un chapitre de l'Invasion demarre : il lui faut la place
            if chapitre_en_cours() then noter("un chapitre demarre, place libre") tout_ranger() return end end
        local pied = a_pied()
        if porte then
            if not pied then abandonner() dire("La boîte est rangée", "The box is put away") else
                local n = "fa_o_" .. porte.f.objet if not porte.p and dispo(n) then porte.p = prendre(n) end
                if porte.p and not porte.bas then
                    if porte.f.seul then local o = porte.f.objet tenir(porte.p, OS.main_d, .085, if o == "chandelle" then -.25 elseif o == "fontaine" then -.10 else 0, if o == "fontaine" then -.075 else -.03, 0, -math.pi / 2, -math.pi / 2) else tenir(porte.p, OS.buste, -.50, .44, 0, 0, math.pi / 2, 0) end
                end
                for _, a in BLOQUES do call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, a, false) end
            end
        end
        if cierge_ then
            if not pied then finir_cierge() elseif not cierge_.p and dispo("fa_o_cierge") and dispo("fa_s0") and dispo("fa_s1") then
                local moi_ = { p = prendre("fa_o_cierge"), fin = temps() + 40 } cierge_ = moi_ tenir(moi_.p, OS.main_g, .085, .16, .02, 0, -math.pi / 2, -math.pi / 2)
                cierge(function(u: number) if cierge_ ~= moi_ then return nil end local ok2, a, b, d = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", moi_.p.h, 0.0, 0.0, .19 - .17 * u) return a, b, d end, 40) noter("cierge allume")
            elseif cierge_.p and temps() > cierge_.fin then finir_cierge() end
        end
        local _, reste = a_lancer() -- la telecommande vient dans la main des qu'une boite attend
        if reste or temps() < geste then
            if not tele and dispo("fa_o_telecommande") then tele = prendre("fa_o_telecommande") end
            local t = tele if t then if pied and not porte then if Pose.poids() < .3 or famille == "tele" or famille == "telec" then tenir(t, OS.main_d, .080, .015, -.030, 0, -math.pi / 2, -math.pi / 2) end elseif t.tenu then lacher(t) voir(t, false) end end
        elseif tele then lacher(tele) rendre(tele) tele = nil end
        if porte or reste then call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, CONTEXTE, false) end
        poser(dt) vivre()
        for i = #fumees, 1, -1 do if temps() > fumees[i].fin then call("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", fumees[i].id, false) table.remove(fumees, i) end end
    end)
    if not ok and not panne then panne = true noter("erreur " .. tostring(e)) end
    if ok_ui then pcall(UI.tick, dt) end
end)
local arrive_t, salue = 0, false
vise.on_tick(function(dt: number)
    if not vise.native.available() then return end
    if not salue then arrive_t += dt if arrive_t > .5 then arrive_t = 0 if Kiki.arrive() then
        salue = true local v = 0 pcall(function() local x: any = (vise :: any).exports if x.has("kiki.menu") then v = x.call("kiki.menu").v or 1 end end)
        local m = if v == 0 then "Fireworks: " .. Kiki.absent elseif v < 3 then "Fireworks: update KIKI MENU to V3 / Mets KIKI MENU a jour (V3)" else nil if m then pcall((vise :: any).subtitle.show, m, 12000) end noter("pret, menu " .. v)
    end end end
    if not joueur() then return end
    if #demandes > 0 then choisir(table.remove(demandes, 1)) end
    if next(STOCK) == nil then return end
    if not complet() then charger(P[1], P[2], P[3] - 30) end
    for _, b in boites do if b.auto and complet() then b.auto = nil allumer(b, .2) end end
    if Kiki.touche("evenement") then demandes = { "fete" } end
    if Kiki.touche("action") or (Kiki.menu and not Kiki.ouvert and vise.input.pad_just_pressed("DPAD_RIGHT") and not vise.input.pad_is_down("LB")) then
        if porte then if porte.p and not porte.bas then deposer() end elseif tele and tele.tenu and a_lancer() then declencher() end
    end
    local fini = true for i = #boites, 1, -1 do local b = boites[i] if b.fini and temps() > b.fini + 2 then rendre(b.p) table.remove(boites, i) else fini = false end end
    if fini and not fete and not porte and not cierge_ and not tele and #vivants == 0 and #plus == 0 and #demandes == 0 then tout_ranger() end
end)
pcall(function() (vise :: any).exports.provide("kiki.feux.fete", function() return fete ~= nil end) end) -- pour les autres mods : l'evenement est en cours
