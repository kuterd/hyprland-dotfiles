hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

local terminal = "kitty"
local menu     = "/home/mac/driftshell/target/release/driftshell launcher"
local files    = "nautilus"
local browser  = "chromium"

hl.on("hyprland.start", function()
    -- The bar and launcher.
    hl.exec_cmd("/home/mac/driftshell/target/release/driftshell")
    hl.exec_cmd("/home/mac/driftshell/target/release/wallpaper")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    -- Give the first workspace a usable shell. Later sessions start empty.
    hl.exec_cmd("sh /usr/share/underlay/desktop/hyprland/first-terminal")
end)

-- The wallpaper moves for a moment whenever the workspace changes.
hl.on("workspace.active", function()
    hl.exec_cmd("/home/mac/driftshell/target/release/wallpaperctl animate")
end)

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 10,
        border_size = 1,
        col = {
            active_border   = "rgba(35b4f0cc)",
            inactive_border = "rgba(ffffff12)",
        },
        layout = "dwindle",
    },

    decoration = {
        rounding = 10,
        shadow = { enabled = true, range = 18, render_power = 3, color = 0x50000000 },
        blur   = { enabled = false },
    },

    animations = { enabled = true },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            clickfinger_behavior = true,
            disable_while_typing = true,
        },
    },

    dwindle = { preserve_split = true },

    -- The tab bar on grouped windows: rounded pills like the bar's buttons.
    group = {
        col = {
            border_active   = "rgba(35b4f0cc)",
            border_inactive = "rgba(ffffff12)",
        },
        groupbar = {
            font_family          = "JetBrains Mono",
            font_size            = 13,
            height               = 24,
            text_color           = "rgba(cdd6f4ff)",
            text_color_inactive  = "rgba(7f849cff)",
            font_weight_active   = "bold",
            gradients            = true,
            gradient_rounding    = 20,
            gradient_round_only_edges = false,
            indicator_height     = 0,
            gaps_in              = 4,
            gaps_out             = 4,
            keep_upper_gap       = false,
            col = {
                active   = "rgba(45475aff)",
                inactive = "rgba(181825ff)",
            },
        },
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        background_color         = "rgb(0d1014)",
    },

    ecosystem = { no_donation_nag = true, no_update_news = true },
})

hl.curve("settle", { type = "bezier", points = { {0.2, 0.9}, {0.1, 1} } })
hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "settle", style = "popin 92%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 4, bezier = "settle" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "settle", style = "slide" })

-- The bar's menus appear at once; the fade made them feel slow.
hl.layer_rule({ match = { namespace = "^launcher$" }, no_anim = true })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local mod = "SUPER"

-- Sway-style keybindings
hl.bind(mod .. " + Return",    hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + D",         hl.dsp.exec_cmd(menu))
-- Window switcher: keep Super held and tap Tab, then let go.
hl.bind(mod .. " + Tab",       hl.dsp.exec_cmd(menu .. " --windows"))
hl.bind(mod .. " + SHIFT + Q", hl.dsp.window.close())
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))

-- Floating: toggle, and switch focus between tiled and floating
hl.bind(mod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + Space", function()
    local w = hl.get_active_window()
    if not w then return end
    hl.dispatch(hl.dsp.window.cycle_next(w.floating and { tiled = true } or { floating = true }))
end)

-- Layout: W = tabbed, E = back to split / toggle split, B and V = next split direction
-- Like Sway: tab every tiled window on the workspace, not just the focused one
function sway_tabbed(w)
    w = w or hl.get_active_window()
    if not w or w.floating or w.group then return end
    local tiled = {}
    for _, o in ipairs(hl.get_workspace_windows(w.workspace)) do
        if not o.floating then table.insert(tiled, o) end
    end
    table.sort(tiled, function(x, y)
        if x.at.x ~= y.at.x then return x.at.x < y.at.x end
        return x.at.y < y.at.y
    end)
    local first = "address:" .. tiled[1].address
    hl.dispatch(hl.dsp.group.toggle({ window = first }))
    local g = hl.get_window(first).group
    if not g then return end
    local active = 1
    for i, o in ipairs(tiled) do
        if i > 1 then g:add(o) end
        if o.address == w.address then active = i end
    end
    hl.dispatch(hl.dsp.group.active({ index = active, window = first }))
end
hl.bind(mod .. " + W", function() sway_tabbed() end)
hl.bind(mod .. " + E", function()
    local w = hl.get_active_window()
    if w and w.group then
        hl.dispatch(hl.dsp.group.toggle())
    else
        hl.dispatch(hl.dsp.layout("togglesplit"))
    end
end)
hl.bind(mod .. " + B", hl.dsp.layout("preselect r"))
hl.bind(mod .. " + V", hl.dsp.layout("preselect d"))
hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd(menu .. " --clipboard"))

-- Left/right walk through tabs first, then leave the group at either end
local function focus(dir)
    return function()
        local w = hl.get_active_window()
        local g = w and w.group
        if g and (dir == "left" or dir == "right") then
            local edge = g.members[dir == "left" and 1 or #g.members]
            if edge.address ~= w.address then
                hl.dispatch(dir == "left" and hl.dsp.group.prev() or hl.dsp.group.next())
                return
            end
        end
        hl.dispatch(hl.dsp.focus({ direction = dir }))
    end
end

-- Focus and move with HJKL or arrows; moving also goes into and out of groups
for key, dir in pairs({ H = "left", J = "down", K = "up", L = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
    hl.bind(mod .. " + " .. key,         focus(dir))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir, group_aware = true }))
end

-- Workspace 10 and scratchpad
hl.bind(mod .. " + 0",             hl.dsp.focus({ workspace = 10 }))
hl.bind(mod .. " + SHIFT + 0",     hl.dsp.window.move({ workspace = 10 }))
hl.bind(mod .. " + minus",         hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:scratch", follow = false }))

-- Resize mode: Super+R, then HJKL or arrows; Enter or Escape to leave
hl.bind(mod .. " + R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    for key, d in pairs({ H = {-20, 0}, J = {0, 20}, K = {0, -20}, L = {20, 0},
                          left = {-20, 0}, down = {0, 20}, up = {0, -20}, right = {20, 0} }) do
        hl.bind(key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
    end
    hl.bind("Return", hl.dsp.submap("reset"))
    hl.bind("escape", hl.dsp.submap("reset"))
end)

for i = 1, 9 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })

hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})
