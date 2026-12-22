local Assert = require("tests.helpers.assert")
local Wow = require("tests.helpers.wow")
local Defaults = require("ShoulderCam.Settings.Defaults")
local Zoom = require("ShoulderCam.Camera.Zoom")
local ZoomMemory = require("ShoulderCam.Camera.ZoomMemory")
local NpcZoom = require("ShoulderCam.Camera.NpcZoom")

local CLOSE_DELAY = 0.5

local function setup(zoom)
  Zoom.Cancel()
  ZoomMemory.Cancel()
  NpcZoom.Stop()
  local W = Wow.Install()
  W.npc = "npc"
  W.zoom = zoom or 20
  local db = {}
  Defaults.Reset(db)
  db.npcZoom = true
  return W, db
end

-- Lets a running zoom finish at `zoom` and forgets the calls so far.
local function settle(W, zoom)
  W.zoom = zoom
  W.Advance(1)
  W.calls = {}
end

local function talk(W, db)
  NpcZoom.OnEvent("GOSSIP_SHOW", db)
  settle(W, 5)
end

local function starts(W)
  return (W.calls.MoveViewInStart or 0) + (W.calls.MoveViewOutStart or 0)
end

local function test_open_zooms_in_to_npc_distance()
  local W, db = setup()

  NpcZoom.OnEvent("GOSSIP_SHOW", db)

  Assert.equal(W.calls.MoveViewInStart, 1)
  Assert.equal(Zoom.Destination(), 5)
  Assert.equal(NpcZoom.IsActive(), true)
end

local function test_open_caps_at_max_distance()
  local _, db = setup()
  db.maxDistance, db.npcDistance = 15, 39

  NpcZoom.OnEvent("QUEST_GREETING", db)

  Assert.equal(Zoom.Destination(), 15)
end

local function test_already_at_or_inside_distance_never_moves()
  for _, zoom in ipairs({ 3, 5 }) do
    local W, db = setup(zoom)

    NpcZoom.OnEvent("GOSSIP_SHOW", db)
    NpcZoom.OnEvent("GOSSIP_CLOSED", db)
    W.Advance(CLOSE_DELAY)

    Assert.equal(starts(W), 0)
    Assert.equal(NpcZoom.IsActive(), false)
  end
end

local function test_open_cancels_pending_remember_save()
  local W, db = setup()
  local saved
  ZoomMemory.onSave = function(_, distance)
    saved = distance
  end
  ZoomMemory.Start("OnFoot")

  talk(W, db)
  W.Advance(5)

  Assert.equal(saved, nil)
end

local function test_close_returns_after_delay()
  local W, db = setup()
  talk(W, db)

  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(0.4)
  Assert.equal(starts(W), 0)
  W.Advance(0.1)

  Assert.equal(W.calls.MoveViewOutStart, 1)
  Assert.equal(Zoom.Destination(), 20)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_second_close_keeps_first_delay()
  local W, db = setup()
  talk(W, db)

  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(0.3)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(0.2)

  Assert.equal(Zoom.Destination(), 20)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_next_page_cancels_close_delay()
  for _, released in ipairs({ false, true }) do
    local W, db = setup()
    talk(W, db)
    if released then
      NpcZoom.Forget()
    end

    NpcZoom.OnEvent("GOSSIP_CLOSED", db)
    NpcZoom.OnEvent("QUEST_DETAIL", db)
    Assert.equal(W.ActiveTimers(), 0)
    W.Advance(5)

    Assert.equal(starts(W), 0)
    Assert.equal(NpcZoom.IsActive(), true)
  end
end

local function test_late_close_of_old_window_is_ignored()
  local W, db = setup()
  talk(W, db)

  NpcZoom.OnEvent("QUEST_DETAIL", db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(5)
  Assert.equal(NpcZoom.IsActive(), true)
  Assert.equal(starts(W), 0)

  NpcZoom.OnEvent("QUEST_FINISHED", db)
  W.Advance(CLOSE_DELAY)
  Assert.equal(Zoom.Destination(), 20)
end

local function test_close_while_idle_is_ignored()
  local W, db = setup()

  NpcZoom.OnEvent("GOSSIP_CLOSED", db)

  Assert.equal(W.ActiveTimers(), 0)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_return_goes_to_running_zoom_target()
  local W, db = setup(15)
  Zoom.To(39, db.transitionSpeed, db.scrollSpeed)
  talk(W, db)

  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)

  Assert.equal(Zoom.Destination(), 39)
end

local function test_talk_again_during_return_keeps_first_distance()
  local W, db = setup()
  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)
  W.zoom = 10

  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)

  Assert.equal(Zoom.Destination(), 20)
end

local function test_talk_inside_distance_after_a_return_stays_put()
  local W, db = setup()
  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)
  settle(W, 20)
  W.zoom = 3

  NpcZoom.OnEvent("GOSSIP_SHOW", db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)

  Assert.equal(starts(W), 0)
end

local function test_no_npc_or_player_unit_is_ignored()
  local W, db = setup()

  W.npc = nil
  NpcZoom.OnEvent("QUEST_DETAIL", db)
  Assert.equal(NpcZoom.IsActive(), false)

  W.npc = "player"
  NpcZoom.OnEvent("QUEST_DETAIL", db)
  Assert.equal(NpcZoom.IsActive(), false)
  Assert.equal(starts(W), 0)
end

local function test_distance_change_waits_for_next_conversation()
  local W, db = setup()
  talk(W, db)

  db.npcDistance = 10
  NpcZoom.OnEvent("QUEST_DETAIL", db)
  Assert.equal(starts(W), 0)

  NpcZoom.OnEvent("QUEST_FINISHED", db)
  W.Advance(CLOSE_DELAY)
  settle(W, 20)
  NpcZoom.OnEvent("GOSSIP_SHOW", db)
  Assert.equal(Zoom.Destination(), 10)
end

local function test_forget_while_talking_stays_put()
  local W, db = setup()
  talk(W, db)

  NpcZoom.Forget()
  NpcZoom.OnEvent("QUEST_DETAIL", db)
  NpcZoom.OnEvent("QUEST_FINISHED", db)
  W.Advance(CLOSE_DELAY)

  Assert.equal(starts(W), 0)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_stop_while_talking_gives_return_distance()
  local W, db = setup()
  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)

  Assert.equal(NpcZoom.Stop(), 20)
  Assert.equal(NpcZoom.IsActive(), false)
  Assert.equal(W.ActiveTimers(), 0)
end

local function test_stop_when_released_gives_nothing()
  local W, db = setup()
  talk(W, db)
  NpcZoom.Forget()
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)

  Assert.equal(NpcZoom.Stop(), nil)
  Assert.equal(NpcZoom.IsActive(), false)
  Assert.equal(W.ActiveTimers(), 0)
end

local function test_stop_gives_distance_only_while_return_runs()
  local W, db = setup()
  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)
  Assert.equal(NpcZoom.Stop(), 20)

  NpcZoom.Return(20, db)
  settle(W, 20)
  Assert.equal(NpcZoom.Stop(), nil)
end

local function test_stop_after_mode_zoom_to_same_distance_gives_nothing()
  local W, db = setup()
  talk(W, db)
  NpcZoom.OnEvent("GOSSIP_CLOSED", db)
  W.Advance(CLOSE_DELAY)
  settle(W, 10)

  NpcZoom.Forget()
  Zoom.To(20, db.transitionSpeed, db.scrollSpeed)

  Assert.equal(NpcZoom.Stop(), nil)
end

return function()
  test_open_zooms_in_to_npc_distance()
  test_open_caps_at_max_distance()
  test_already_at_or_inside_distance_never_moves()
  test_open_cancels_pending_remember_save()
  test_close_returns_after_delay()
  test_second_close_keeps_first_delay()
  test_next_page_cancels_close_delay()
  test_late_close_of_old_window_is_ignored()
  test_close_while_idle_is_ignored()
  test_return_goes_to_running_zoom_target()
  test_talk_again_during_return_keeps_first_distance()
  test_talk_inside_distance_after_a_return_stays_put()
  test_no_npc_or_player_unit_is_ignored()
  test_distance_change_waits_for_next_conversation()
  test_forget_while_talking_stays_put()
  test_stop_while_talking_gives_return_distance()
  test_stop_when_released_gives_nothing()
  test_stop_gives_distance_only_while_return_runs()
  test_stop_after_mode_zoom_to_same_distance_gives_nothing()
end
