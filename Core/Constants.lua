local addonName, ns = ...
if type(ns) ~= "table" then
  ns = {}
end

local Constants = {
  VERSION = "v1.4.0",
  -- Name players see; the folder, saved variables and slash commands keep "ShoulderCam".
  DISPLAY_NAME = "Shoulder Cam",

  -- Zoom: a smaller difference to the target does nothing; after the
  -- transition timer, a remainder of at least this much is corrected.
  ZOOM_PRECISION = 0.1,
  ZOOM_MIN_CORRECTION = 0.04,

  -- Remember zoom: seconds between stable-read polls, seconds before giving
  -- up, and the yards a stored distance rounds to.
  REMEMBER_POLL = 0.25,
  REMEMBER_BUDGET = 3,
  REMEMBER_ROUND = 0.5,

  -- Camera distance range in yards; cameraDistanceMaxZoomFactor = max distance / 15.
  DISTANCE_MIN = 1,
  DISTANCE_MAX = 39,
  ZOOM_FACTOR_YARDS = 15,

  -- NPC zoom: the window each event opens or closes, and the seconds a closed
  -- window may take to be replaced by the next page before the camera returns.
  NPC_OPEN_EVENTS = {
    GOSSIP_SHOW = "chat",
    QUEST_GREETING = "quest",
    QUEST_DETAIL = "quest",
    QUEST_PROGRESS = "quest",
    QUEST_COMPLETE = "quest",
  },
  NPC_CLOSE_EVENTS = { GOSSIP_CLOSED = "chat", QUEST_FINISHED = "quest" },
  NPC_CLOSE_DELAY = 0.5,

  -- Shoulder offset animation runs at 30 Hz.
  OFFSET_TICK = 1 / 30,

  -- GetShapeshiftFormID values that count as mounted when
  -- "Druid travel forms count as mounted" is on.
  DRUID_MOUNT_FORMS = { [3] = true, [4] = true, [27] = true, [29] = true, [48] = true },
}

ns.Constants = Constants
return Constants
