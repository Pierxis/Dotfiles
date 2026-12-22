
-- AI websites opened from the left sidebar (scripts/ai-web.sh): docked on the left, next to the bar
local ai_web = "^chrome-(chatgpt\\.com|manus\\.im|gemini\\.google\\.com)__.*$"
hl.window_rule({match = {class = ai_web }, float = true})
hl.window_rule({match = {class = ai_web }, size = {"600", "(monitor_h-20)"} })
hl.window_rule({match = {class = ai_web }, move = {"61", "10"} })

-- Hide the AI windows (without closing them) when you click elsewhere or switch to another AI.
-- They wait in the hidden workspace special:ai until their sidebar button is pressed again.
local normal_follow_mouse = hl.get_config("input.follow_mouse") or 1
local normal_float_switch = hl.get_config("input.float_switch_override_focus") or 1

local function is_ai(w)
    local c = w.class or ""
    return c:find("^chrome%-chatgpt%.com__") or c:find("^chrome%-manus%.im__") or c:find("^chrome%-gemini%.google%.com__")
end

-- Login popups and file pickers belong to the AI window, so they must not hide it
local function is_helper(w)
    local c = w.class or ""
    return c:find("portal") or (w.floating and c:find("chrome"))
end

local function update_ai_windows()
    local active = hl.get_active_window()
    if active and not is_ai(active) and is_helper(active) then return end
    local ai_active = active and is_ai(active)
    -- While an AI is in front, focus changes on click and not just by moving the mouse away
    hl.config({ input = {
        follow_mouse = ai_active and 2 or normal_follow_mouse,
        float_switch_override_focus = ai_active and 0 or normal_float_switch,
    } })
    for _, w in ipairs(hl.get_windows()) do
        local hidden = w.workspace and w.workspace.name == "special:ai"
        if is_ai(w) and not hidden and not (ai_active and w.address == active.address) then
            hl.dispatch(hl.dsp.window.move({ workspace = "special:ai", follow = false, window = "address:" .. w.address }))
        end
    end
end

hl.on("window.active", function()
    hl.timer(update_ai_windows, { timeout = 60, type = "oneshot" })
end)

-- Clicking the empty desktop or the bar doesn't change the active window, so handle that click here
local function contains(w, p)
    local x, y = w.at.x or w.at[1], w.at.y or w.at[2]
    local width, height = w.size.x or w.size[1], w.size.y or w.size[2]
    return p.x >= x and p.x <= x + width and p.y >= y and p.y <= y + height
end

hl.bind("mouse:272", function()
    local active, cursor = hl.get_active_window(), hl.get_cursor_pos()
    if not (active and cursor and active.workspace and is_ai(active)) then return end
    for _, w in ipairs(hl.get_windows()) do
        if w.workspace and w.workspace.name == active.workspace.name and contains(w, cursor) then return end
    end
    hl.dispatch(hl.dsp.window.move({ workspace = "special:ai", follow = false, window = "address:" .. active.address }))
end, { non_consuming = true })

-- scrcpy (celular): ventana flotante, para que cambie de forma al girar el telefono
hl.window_rule({match = {class = "^scrcpy$" }, float = true})
hl.window_rule({match = {class = "^scrcpy$" }, center = true})
