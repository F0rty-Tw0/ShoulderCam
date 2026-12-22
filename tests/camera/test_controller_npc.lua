local Assert = require("tests.helpers.assert")
local Helper = require("tests.helpers.controller")
local Defaults = require("ShoulderCam.Settings.Defaults")
local Controller = require("ShoulderCam.Camera.Controller")
local NpcZoom = require("ShoulderCam.Camera.NpcZoom")
local Zoom = require("ShoulderCam.Camera.Zoom")

local CLOSE_DELAY = 0.5

-- On foot at 39 yd with the NPC zoom on, settled.
local function setup(overrides)
  local settings = { npcZoom = true }
  for key, value in pairs(overrides or {}) do
    settings[key] = value
  end
  local W, db = Helper.setup(settings)
  W.npc = "npc"
  W.zoom = 39
  W.Fire("PLAYER_ENTERING_WORLD")
  W.Advance(5)
  Helper.clearLogs(W)
  return W, db
end

-- In an open chat window, zoomed in to 5 yd, settled.
local function setupTalking(overrides)
  local W, db = setup(overrides)
  W.Fire("GOSSIP_SHOW")
  W.zoom = 5
  W.Advance(1)
  Helper.clearLogs(W)
  return W, db
end

local function closeChat(W)
  W.Fire("GOSSIP_CLOSED")
  W.Advance(CLOSE_DELAY)
end

local function startFlight(W)
  W.onTaxi = true
  W.Fire("PLAYER_CONTROL_LOST")
  Assert.equal(Controller.ActiveMode(), "paused")
end

local function startCombat(W)
  W.inCombat = true
  W.Fire("PLAYER_REGEN_DISABLED")
  Assert.equal(Controller.ActiveMode(), "combat")
end

local function test_chat_zooms_in_and_back()
  local W = setup()

  W.Fire("GOSSIP_SHOW")
  Assert.equal(Zoom.Destination(), 5)
  W.zoom = 5
  W.Advance(1)
  closeChat(W)

  Assert.equal(Zoom.Destination(), 39)
  Assert.equal(#W.setCVarCalls, 0)
end

local function test_option_change_registers_and_unregisters_events()
  local W, db = setup()
  local frame = Helper.frame(W)

  db.npcZoom = false
  Controller.OnSettingChanged("npcZoom")
  Assert.equal(frame:IsEventRegistered("GOSSIP_SHOW"), false)

  db.npcZoom = true
  Controller.OnSettingChanged("npcZoom")
  Assert.equal(frame:IsEventRegistered("GOSSIP_SHOW"), true)
end

local function test_manual_zoom_while_talking_wins_and_is_not_remembered()
  local W, db = setupTalking()

  _G.CameraZoomOut(1)
  _G.CameraZoomOut(1)
  W.zoom = 12
  W.Advance(5)
  Assert.equal(NpcZoom.IsActive(), true)
  closeChat(W)

  Assert.equal(db.distanceOnFoot, 39)
  Assert.equal(Helper.zoomStarts(W), 0)
end

local function test_scroll_just_before_talking_does_not_save_npc_distance()
  local W, db = setup()

  _G.CameraZoomIn(1)
  W.Fire("GOSSIP_SHOW")
  W.zoom = 5
  W.Advance(5)

  Assert.equal(db.distanceOnFoot, 39)
end

local function test_combat_zoom_wins_and_nothing_returns()
  local W = setupTalking({ combatEnabled = true, distanceCombat = 30 })

  startCombat(W)
  Assert.equal(Zoom.Destination(), 30)
  W.zoom = 30
  W.Advance(5)
  Helper.clearLogs(W)
  closeChat(W)

  Assert.equal(Helper.zoomStarts(W), 0)
end

local function test_mode_zoom_when_released_runs_and_stays_released()
  local W = setupTalking({ combatEnabled = true, distanceCombat = 30 })

  _G.CameraZoomOut(1)
  startCombat(W)
  Assert.equal(Zoom.Destination(), 30)
  Assert.equal(NpcZoom.IsActive(), true)
  W.zoom = 30
  W.Advance(5)
  Helper.clearLogs(W)
  closeChat(W)

  Assert.equal(Helper.zoomStarts(W), 0)
end

local function test_mode_change_without_zoom_keeps_return()
  local W = setupTalking({ combatEnabled = true, zoomCombat = false })

  startCombat(W)
  Assert.equal(Helper.zoomStarts(W), 0)
  closeChat(W)

  Assert.equal(Zoom.Destination(), 39)
end

local function test_flight_while_talking_returns_at_once()
  local W = setupTalking()

  startFlight(W)

  Assert.equal(Zoom.Destination(), 39)
  Assert.equal(W.calls.MoveViewOutStart, 1)
end

local function test_flight_during_return_finishes_return()
  local W = setupTalking()
  closeChat(W)
  W.zoom = 10

  startFlight(W)

  Assert.equal(Zoom.IsRunning(), true)
  Assert.equal(Zoom.Destination(), 39)
end

local function test_paused_then_off_during_return_finishes_return()
  local W, db = setupTalking()
  closeChat(W)
  W.zoom = 10
  startFlight(W)

  db.enabled = false
  Controller.OnSettingChanged("enabled")

  Assert.equal(Controller.ActiveMode(), "off")
  Assert.equal(Zoom.IsRunning(), true)
  Assert.equal(Zoom.Destination(), 39)
end

local function test_off_cancels_ordinary_mode_zoom()
  local W, db = setupTalking({ combatEnabled = true })
  closeChat(W)
  W.zoom = 39
  W.Advance(5)
  W.zoom = 20
  startCombat(W)
  Assert.equal(Zoom.Destination(), 39)

  db.enabled = false
  Controller.OnSettingChanged("enabled")

  Assert.equal(Zoom.IsRunning(), false)
end

local function test_loading_screen_without_close_event_returns()
  local W = setupTalking({ zoomOnFoot = false })

  W.Fire("PLAYER_ENTERING_WORLD")

  Assert.equal(NpcZoom.IsActive(), false)
  Assert.equal(Zoom.Destination(), 39)
end

local function test_loading_screen_mode_zoom_wins_over_return()
  local W, db = setupTalking()
  db.distanceOnFoot = 30

  W.Fire("PLAYER_ENTERING_WORLD")

  Assert.equal(NpcZoom.IsActive(), false)
  Assert.equal(Zoom.Destination(), 30)
end

local function test_npc_events_ignored_while_paused()
  local W = setup()
  startFlight(W)

  W.Fire("GOSSIP_SHOW")

  Assert.equal(Helper.zoomStarts(W), 0)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_option_off_while_talking_returns()
  local W, db = setupTalking()

  db.npcZoom = false
  Controller.OnSettingChanged("npcZoom")

  Assert.equal(Zoom.Destination(), 39)
  Assert.equal(NpcZoom.IsActive(), false)
end

local function test_option_off_during_return_changes_nothing()
  local W, db = setupTalking()
  closeChat(W)
  Helper.clearLogs(W)

  db.npcZoom = false
  Controller.OnSettingChanged("npcZoom")

  Assert.equal(Helper.zoomStarts(W), 0)
  Assert.equal(Zoom.IsRunning(), true)
  Assert.equal(Zoom.Destination(), 39)
end

local function test_defaults_while_talking_zooms_once()
  local W, db = setupTalking()

  Defaults.Reset(db)
  Controller.OnSettingChanged("*defaults")

  Assert.equal(Helper.zoomStarts(W), 1)
  Assert.equal(Zoom.Destination(), 39)
  Assert.equal(NpcZoom.IsActive(), false)
end

return function()
  test_chat_zooms_in_and_back()
  test_option_change_registers_and_unregisters_events()
  test_manual_zoom_while_talking_wins_and_is_not_remembered()
  test_scroll_just_before_talking_does_not_save_npc_distance()
  test_combat_zoom_wins_and_nothing_returns()
  test_mode_zoom_when_released_runs_and_stays_released()
  test_mode_change_without_zoom_keeps_return()
  test_flight_while_talking_returns_at_once()
  test_flight_during_return_finishes_return()
  test_paused_then_off_during_return_finishes_return()
  test_off_cancels_ordinary_mode_zoom()
  test_loading_screen_without_close_event_returns()
  test_loading_screen_mode_zoom_wins_over_return()
  test_npc_events_ignored_while_paused()
  test_option_off_while_talking_returns()
  test_option_off_during_return_changes_nothing()
  test_defaults_while_talking_zooms_once()
end
