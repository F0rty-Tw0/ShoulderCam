local addonName, ns = ...
if type(ns) ~= "table" then
  ns = {}
end

local Constants = ns.Constants or require("ShoulderCam.Core.Constants")
local Zoom = ns.Zoom or require("ShoulderCam.Camera.Zoom")
local ZoomMemory = ns.ZoomMemory or require("ShoulderCam.Camera.ZoomMemory")

local min = math.min

local OPEN_EVENTS = Constants.NPC_OPEN_EVENTS
local CLOSE_EVENTS = Constants.NPC_CLOSE_EVENTS
local CLOSE_DELAY = Constants.NPC_CLOSE_DELAY
local ZOOM_PRECISION = Constants.ZOOM_PRECISION

-- Zooms in while an NPC's chat or quest window is open and back afterwards
-- (SPEC.md → Zoom → NPC zoom). The Controller feeds it events and tells it
-- when another zoom wins (Forget) or the conversation must end now (Stop).
local NpcZoom = {}

local window -- "chat" or "quest" while a conversation is open
-- Where the camera goes back to; nil once another zoom won. Kept after the
-- return starts, so Stop can tell that the return is still running.
local returnDistance
local closeTimer

local function cancelCloseTimer()
  if closeTimer then
    closeTimer:Cancel()
    closeTimer = nil
  end
end

-- Quests shared by a player or popping up on their own have no NPC to zoom to.
local function hasNpc()
  return _G.UnitExists("npc") and not _G.UnitIsPlayer("npc")
end

local function open(opened, db)
  cancelCloseTimer()
  local starting = window == nil
  window = opened
  if not starting then
    return
  end
  -- A pending save would store the NPC distance as the mode's distance.
  ZoomMemory.Cancel()
  returnDistance = nil
  local from = Zoom.Destination()
  local target = min(db.npcDistance, db.maxDistance)
  if from - target >= ZOOM_PRECISION then
    returnDistance = from
    Zoom.To(target, db.transitionSpeed, db.scrollSpeed)
  end
end

-- The next page may open right after this window closes, so wait a moment.
local function close(db)
  if closeTimer then
    return
  end
  closeTimer = _G.C_Timer.NewTimer(CLOSE_DELAY, function()
    closeTimer = nil
    window = nil
    if returnDistance then
      NpcZoom.Return(returnDistance, db)
    end
  end)
end

function NpcZoom.OnEvent(event, db)
  local opened = OPEN_EVENTS[event]
  if opened then
    if hasNpc() then
      open(opened, db)
    end
  elseif window and CLOSE_EVENTS[event] == window then
    -- A late close of the previous window does not match and changes nothing.
    close(db)
  end
end

function NpcZoom.IsActive()
  return window ~= nil
end

-- A manual zoom or the active mode's own zoom won: nothing to go back to.
function NpcZoom.Forget()
  returnDistance = nil
end

-- Ends the conversation. Returns the distance the camera still has to go back
-- to, or nil. Call it before cancelling a running zoom.
function NpcZoom.Stop()
  local returning = Zoom.IsRunning() and Zoom.Destination() == returnDistance
  local distance = (window or returning) and returnDistance or nil
  cancelCloseTimer()
  window = nil
  returnDistance = nil
  return distance
end

function NpcZoom.Return(distance, db)
  returnDistance = distance
  Zoom.To(distance, db.transitionSpeed, db.scrollSpeed)
end

ns.NpcZoom = NpcZoom
return NpcZoom
