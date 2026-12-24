"""BonhommeHUD swing and wand bars, the adversarial pass: try to break them the way a real fight would, in the mock game
under Lua 5.1 (lupa). No game needed. Exit 1 when a check fails.

Every check here
fires the events the client would send and asserts what a bar does on screen: that it starts, counts down and stops.
A check that only looks at whether frames were drawn proves nothing, which is how the melee bar shipped dead twice.

What this file adds over test_bonhommehud_swing.py:

1. Secret values that behave like the client's. The client can hand addons "secret" values (12.0 rules, present in the
   Forever client's own API docs: C_Secrets, issecretvalue, SecretWhenUnitStatsRestricted on UnitAttackSpeed,
   UnitRangedDamage and GetUnitSpeed, SecretWhenUnitSpellCastRestricted on UNIT_SPELLCAST_SUCCEEDED). Tainted code may
   store and pass them, but comparing them or doing arithmetic with them is an immediate Lua error (warcraft.wiki.gg,
   "Secret Values"). Here a secret is a table whose type() reports the real type ("number"), whose <, <=, arithmetic,
   length, indexing and calls all raise, and that issecretvalue() recognises. A mock secret that type() calls "table"
   would be filtered out by any type check and let broken code pass, so this one says "number".
   What Lua 5.1 cannot copy: an == or ~= between a secret and a plain value of the same type raises in the client but
   is a quiet false here (Lua only calls __eq when both sides are tables), and an if-test on a secret boolean raises in
   the client but is true here. So comparisons of a secret spell ID or unit token are covered by the source checks in
   section 9, not by running them.
2. Everything the client is documented to restrict: the 7 events and 281 functions that carry HasRestrictions = true
   in the Forever client's generated API docs (Gethe/wow-ui-source, branch forever, commit 733304d) are refused and
   recorded here, the way the combat log is, over a whole session of commands, combat, swings, zoning and reloads.
3. The play cases: weapon swap mid-swing, haste up and down mid-swing, dual wield at two speeds, melee then wand in
   one fight, zoning, dying, /reload with a swing in flight, /bhud wand and /bhud swing switched off and on fifty
   times, absurd event payloads, and the saved switches across a reload.
4. What happens after an error: whether the bars come back, and whether /bhud wand still tells the truth.

KNOWN below lists the checks that fail on the code as it stands, each with how LP would notice it in play. A KNOWN
check that starts passing fails the run on purpose, so the list cannot go stale: delete its line when it is fixed.

Runs against whichever Swing.lua is in the tree: 1.9.2 (the wand bar on the Shoot cast) or 1.9.3 and later (every bar
on the game's PLAYER_SWING event). Sections that only make sense for one of them say so and are skipped for the other.
"""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lupa.lua51 import LuaRuntime
from bhud_mock import MOCK, HERE

ROOT = os.path.abspath(os.path.join(HERE, '..'))
ADDON = os.path.join(ROOT, 'addons', 'BonhommeHUD')
FILES = ('BonhommeHUD.lua', 'PlanData.lua', 'Plan.lua', 'Swing.lua')
SRC = {n: open(os.path.join(ADDON, n), encoding='utf-8').read() for n in FILES}
SWING_SRC = SRC['Swing.lua']
V193 = 'PLAYER_SWING' in re.sub(r'--[^\n]*', '', SWING_SRC)       # 1.9.3+: the bars run on the game's swing event
VERSION = re.search(r'## Version: (\S+)', open(os.path.join(ADDON, 'BonhommeHUD.toc'), encoding='utf-8').read()).group(1)

# ------------------------------------------------------------------------------------------------ known defects
# name of the check -> how LP would notice it in play. Fixed ones must be deleted (a passing KNOWN check fails the run).
KNOWN_ALL = {}
KNOWN_192 = {
    'after a one-off error, the next shot still draws the bar':
        'one error anywhere in the swing code hides every bar until /reload, for the rest of the session',
    'once the bars stop, /bhud wand on starts them again without a /reload':
        'only /reload brings the bars back after an error',
    'once the bars stop, /bhud wand status says so':
        '/bhud wand keeps saying ON while nothing is drawn, so a dead bar looks like a quiet one',
    'once the bars stop, /bhud wand test does not claim to show them':
        '/bhud wand test says it is showing the bar for 8 seconds and nothing appears',
    'zoned mid-wand and nothing since: no bar hanging on screen after 10 s':
        'only if the game sends no "stopped" event when a loading screen ends your wand (not known): '
        'a full, frozen bar sits under your cast bar until you next wand',
    'died mid-wand and nothing since: no bar hanging on screen after 10 s':
        'the same, for dying while wanding (only if the game sends no "stopped" event then)',
    'a 1.9.3 table with the wand off keeps it off after a revert to 1.9.2':
        'after a revert from 1.9.3 to 1.9.2, the wand bar comes back ON whatever you had chosen',
    'secret movement speed: the wand bar keeps running':
        'if the client makes your own speed secret in combat, the wand bar dies on the first frame of the fight',
    'secret wand speed: the shot is still timed':
        'if the client makes your own weapon speed secret in combat, the first wand shot kills the bar',
    'after /reload mid-wand, the next shot shows the bar':
        'after a /reload while wanding, the bar stays hidden until you stop and restart Shoot',
}
VT = tuple(int(x) for x in re.findall(r'\d+', VERSION)[:3])
# 1.9.3 and 1.9.4 only: 1.9.5 records each swing's time even when its duration is hidden (PR 23).
KNOWN_193 = {} if VT >= (1, 9, 5) else {
    'after /reload mid-fight with every speed hidden, the second swing times the bar from the gap':
        'only if the game hides the swing duration itself (its docs say it never does) and you /reload mid-fight: '
        'the swing bars never count until you leave combat (Codex review of PR 19, Swing.lua OnSwing: the time of a '
        'swing is kept only when its duration is known, so the time-since-last-swing fallback never gets a first time)',
}
KNOWN = dict(KNOWN_ALL, **(KNOWN_193 if V193 else KNOWN_192))

res, known_hit, fixed = [], [], []


def check(name, got, want):
    ok = got == want
    if name in KNOWN:
        if ok:
            fixed.append(name)
            res.append(False)
            print('FIXED', name, '-- delete it from KNOWN in this file')
        else:
            known_hit.append(name)
            print('KNOWN', name, '(got %r, want %r) -- in play: %s' % (got, want, KNOWN[name]))
        return
    res.append(ok)
    print('ok  ' if ok else 'FAIL', name, '' if ok else '(got %r, want %r)' % (got, want))


def near(a, b, eps=1e-6):
    return a is not None and not isinstance(a, bool) and abs(a - b) < eps


# ------------------------------------------------------------------------------------------------ the client
# secrets: loaded before the addon, so the string.format and math functions the addon captures at load are these
SECRETS = r'''
local rawtype, rawtostring, rawformat = type, tostring, string.format
SECRET_MT = {}
local function boom() error("attempt to use a secret value (comparison, arithmetic, length, index or call)", 2) end
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm", "__len", "__call", "__newindex" }) do SECRET_MT[k] = boom end
SECRET_MT.__index = function(_, k) error("attempt to index a secret value", 2) end
SECRET_MT.__eq = function() error("attempt to compare two secret values", 2) end
SECRET_MT.__tostring = function() return "<secret>" end
function secret(v, t) return setmetatable({ [1] = v, [2] = t or rawtype(v) }, SECRET_MT) end
local function isS(v) return rawtype(v) == "table" and getmetatable(v) == SECRET_MT end
-- the real type, as the client reports it
function type(v) if isS(v) then return rawget(v, 2) end return rawtype(v) end
-- concatenation and string.format accept secrets and give a secret string, as in the client
SECRET_MT.__concat = function() return secret("<secret text>", "string") end
string.format = function(f, ...)
  for i = 1, select("#", ...) do if isS((select(i, ...))) then return secret("<secret text>", "string") end end
  return rawformat(f, ...)
end
format = string.format
issecretvalueCalls, issecretvalueMode = 0, "normal"
function issecretvalue(v)
  issecretvalueCalls = issecretvalueCalls + 1
  if issecretvalueMode == "throws" and isS(v) then error("issecretvalue refused a secret", 2) end
  return isS(v)
end
function canaccessvalue(v) return not isS(v) end
'''

GAME = r'''
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
-- the player: weapon speeds and movement, each of which the client may make secret (SecretWhenUnitStatsRestricted)
mh, oh, rs, wand, speed = 3.6, nil, nil, 1.8, 0
statsSecret = false
local function S(v) if statsSecret and v ~= nil then return secret(v) end return v end
function UnitAttackSpeed(u) if u ~= "player" then return nil end return S(mh), S(oh), S(rs) end
function UnitRangedDamage(u) if u ~= "player" then return nil end return S(wand), S(10), S(20), S(0), S(0), S(1) end
function GetUnitSpeed(u) return S(speed), S(7), S(7), S(4.72) end
function UnitLevel() return 24 end
function UnitAffectingCombat() return combat end
loadedAddons = {}
C_AddOns = { IsAddOnLoaded = function(n) return loadedAddons[n] or false end }
function GetSpellInfo(id) if id == 5019 then return "Shoot" elseif id == 75 then return "Auto Shot" end end
C_Spell = { GetSpellInfo = function() return nil end,
  GetSpellName = function(id) if type(id) == "table" then return secret("Shoot", "string") end return GetSpellInfo(id) end }
-- the swing types, as Enum.PlayerSwingType (MainHand 0, OffHand 1, Ranged 2)
Enum = setmetatable({ PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 } },
  { __index = function() return setmetatable({}, { __index = function() return nil end }) end })
-- range: nil when no check could be made (no target)
inRange = nil
C_SwingTimer = { IsTargetWithinSwingRange = function(kind) return inRange end, EnableRangeCheck = function() end }
-- Forever's specs: C_SpecializationInfo only. The global GetSpecialization comes from Blizzard_DeprecatedSpecialization,
-- whose .toc says AllowLoadGameType: classic, standard (not Forever's camelot), so it is not set here unless a test asks.
spec = nil         -- { role = "HEALER", stat = 4 } for a holy paladin, nil for no spec
C_SpecializationInfo = {
  GetSpecialization = function() return spec and 1 or 0 end,
  GetSpecializationInfo = function(i) if spec and i == 1 then return 65, "Holy", "", 0, spec.role, spec.stat end end }
-- record what the bars draw
local orig = NewObject
function NewObject(...)
  local o = orig(...)
  o.SetColorTexture = function(self, r, g, b, a) self.color = { r, g, b, a } end
  o.SetText = function(self, t) self.text = t end
  o.SetFont = function(self, f, s, fl) self.font = { f, s, fl } end
  return o
end
ElvUF_PlayerCastbarMover = NewObject("Frame", "ElvUF_PlayerCastbarMover")
ElvUF_PlayerCastbarMover.w, ElvUF_PlayerCastbarMover.h = 220, 18
-- one frame of the client: the clock moves dt, every OnUpdate runs with that elapsed time
function frame(dt)
  advance(dt)
  for i = 1, #frames do local f = frames[i] local s = f.scripts.OnUpdate if s then s(f, dt) end end
end
function play(seconds) local n = math.floor(seconds / 0.02 + 0.5) for _ = 1, n do frame(0.02) end end
-- one wand shot as the client sends it: the Shoot cast succeeding and (Forever) the ranged swing. 1.9.2 listens to the
-- first, 1.9.3 to the second; neither is sent here unless the test says the client sends it.
function shot(dur, withCast, withSwing)
  if withCast ~= false then fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3-0-0-5019-0", 5019, 1) end
  if withSwing ~= false then fire("PLAYER_SWING", dur or 1.8, 2) end
end
-- 1.26.0: the big look names the bars as the game does
NAMED = { SWING = "Main Hand", ["OFF HAND"] = "Off Hand", WAND = "Wand", RANGED = "Ranged" }
function bar(label) for _, f in ipairs(created) do if f.labelText == label or f.labelText == NAMED[label] then return f end end end
function visible(label)
  local b = bar(label)
  if not b or not b.shown or (b.alpha or 1) <= 0.01 then return false end
  return BonhommeHUDSwing and BonhommeHUDSwing.shown == true or false
end
function fill(label) local b = bar(label) if not b or not b.fill.w then return nil end return b.fill.w / 218 end
function timetext(label) local b = bar(label) return b and b.time.text end
function onupdates() local n = 0 for _, f in ipairs(frames) do if f.scripts.OnUpdate then n = n + 1 end end return n end
function listening(e) local n = 0 for _, f in ipairs(frames) do if f.ev[e] then n = n + 1 end end return n end
'''

# the client's restricted API (HasRestrictions = true in Blizzard_APIDocumentationGenerated, branch forever, 733304d)
RESTRICTED_EVENTS = ('COMBAT_LOG_APPLY_FILTER_SETTINGS COMBAT_LOG_EVENT COMBAT_LOG_EVENT_UNFILTERED '
                     'COMBAT_LOG_REFILTER_ENTRIES MINIMAP_PING UNIT_PING_PIN_ADDED UNIT_PING_PIN_REMOVED').split()
RESTRICTED_FUNCS = '''AddAccessRestrictions AddForbiddenAspects AddSecretAspect AssistUnit C_AchievementTelemetry.LinkAchievementInClub
C_AchievementTelemetry.LinkAchievementInWhisper C_AddOnProfiler.AddPerformanceMessageShown C_AnimaDiversion.SelectAnimaNode
C_AuctionHouse.CancelAuction C_AuctionHouse.ConfirmPostCommodity C_AuctionHouse.ConfirmPostItem C_AuctionHouse.PlaceBid
C_AuctionHouse.PostCommodity C_AuctionHouse.PostItem C_AuctionHouse.StartCommoditiesPurchase C_AzeriteEssence.ActivateEssence
C_AzeriteEssence.SetPendingActivationEssence C_Bank.PurchaseBankTab C_BattleNet.InstallHighResTextures C_BattleNet.SearchFriends
C_BattleNet.SendTitleFriendInviteByName C_BattleNet.SendWhisper C_BattleNet.SetAFK C_BattleNet.SetAppearOffline C_BattleNet.SetBlocked
C_BattleNet.SetCustomMessage C_BattleNet.SetDND C_Calendar.AddEvent C_Calendar.UpdateEvent C_CatalogShop.BulkPurchaseProducts
C_CatalogShop.GetProductInfo C_CatalogShop.ProductDisplayedTelemetry C_CatalogShop.ProductSelectedTelemetry C_CatalogShop.PurchaseProduct
C_ChatInfo.PerformEmote C_ChatInfo.SendChatMessage C_ClassTalents.SwitchToLoadoutByIndex C_ClassTalents.SwitchToLoadoutByName
C_ClassTalents.SwitchToSpecializationByIndex C_ClassTalents.SwitchToSpecializationByName C_ClickBindings.ExecuteBinding
C_ClickBindings.ResetCurrentProfile C_ClickBindings.SetProfileByInfo C_Club.AcceptInvitation C_Club.AssignMemberRole C_Club.CreateClub
C_Club.CreateStream C_Club.CreateTicket C_Club.DeclineInvitation C_Club.DestroyClub C_Club.DestroyMessage C_Club.DestroyStream
C_Club.DestroyTicket C_Club.EditClub C_Club.EditMessage C_Club.EditStream C_Club.GetLastTicketResponse C_Club.KickMember
C_Club.LeaveClub C_Club.RedeemTicket C_Club.RevokeInvitation C_Club.SendCharacterInvitation C_Club.SendInvitation C_Club.SendMessage
C_Club.SendTitleFriendRequest C_Club.SetAvatarTexture C_Club.SetClubMemberNote C_ClubFinder.ApplicantAcceptClubInvite
C_ClubFinder.ApplicantDeclineClubInvite C_ClubFinder.CancelMembershipRequest C_ClubFinder.PostClub C_ClubFinder.RequestClubsList
C_ClubFinder.RequestMembershipToClub C_ClubFinder.RespondToApplicant C_CombatAudioAlert.AddToKnownTargetingList
C_CombatAudioAlert.RemoveFromKnownTargetingList C_CombatLog.ApplyFilterSettings C_CombatLogSecure.AddEventFilter
C_CombatLogSecure.ClearEventFilters C_CombatLogSecure.CreateCombatLogMessage C_CombatLogSecure.GetCurrentEntryInfo
C_CombatLogSecure.GetCurrentEventInfo C_CombatLogSecure.GetEntryCount C_CombatLogSecure.SeekToNewestEntry
C_CombatLogSecure.SeekToPreviousEntry C_CombatLogSecure.ShouldShowCurrentEntry C_CraftingOrders.ClaimOrder C_CraftingOrders.PlaceNewOrder
C_CurrencyInfo.RequestCurrencyFromAccountCharacter C_CurrencyInfo.SetCurrencyFilter C_Discord.Authorize C_Discord.GetDiscordChannelName
C_Discord.GetDiscordUserID C_Discord.GetDiscordUserName C_Discord.GetDisplayNameType C_Discord.GetGuildLinkStatus
C_Discord.GetNumDiscordChannels C_Discord.GetNumDiscordServers C_Discord.GetServerLinkableChannels C_Discord.GetServerName
C_Discord.GuildLink C_Discord.GuildUnlink C_Discord.IsGuildChannelLinked C_Discord.IsGuildSettingSet C_Discord.IsUserOAuthed
C_Discord.RefreshAuth C_Discord.SetGuildSetting C_Discord.UpdateDiscordServers C_Discord.UpdateGuildLobby C_EncounterJournal.OnClose
C_EncounterJournal.OnOpen C_EncounterJournal.SetTab C_ExpansionTrial.OnTrialLevelUpDialogClicked C_ExpansionTrial.OnTrialLevelUpDialogShown
C_ExternalEventURL.LaunchURL C_FriendList.AddFriend C_FriendList.AddOrRemoveFriend C_FriendList.SendWho C_GamePad.AddSDLMapping
C_GamePad.ApplyConfigs C_GamePad.DeleteConfig C_GamePad.SetConfig C_GuildInfo.GetInfoText C_GuildInfo.GetMOTD C_GuildInfo.RemoveFromGuild
C_GuildInfo.RequestGuildRename C_GuildInfo.RequestGuildRenameRefund C_GuildInfo.SetGuildRankOrder C_GuildInfo.SetInfoText
C_GuildInfo.SetMOTD C_GuildInfo.SetNote C_Housing.ResetHouse C_Housing.ReturnAfterVisitingHouse C_Housing.TeleportHome
C_Housing.VisitHouse C_HousingCatalog.HousingMarketActionAddToCart C_HousingCatalog.HousingMarketActionClearCart
C_HousingCatalog.HousingMarketActionRemoveFromCart C_HousingCatalog.HousingMarketActionViewBundle
C_HousingCatalog.HousingMarketActionViewInStore C_HousingDecor.GetAllPlacedDecor C_HousingDecor.RemovePlacedDecorEntry
C_HousingDecor.SetPlacedDecorEntryHovered C_HousingDecor.SetPlacedDecorEntrySelected C_Item.ConfirmDeleteItem C_Item.DeleteItem
C_ItemInteraction.PerformItemInteraction C_KeyBindings.ActivateBindingContext C_KeyBindings.DeactivateBindingContext
C_LFGList.CreateListing C_LFGList.ReportGroupAsAdvertisement C_LFGList.Search C_LFGList.SetEntryTitle C_LFGList.UpdateListing
C_LiveEvent.OnLiveEventBannerClicked C_LiveEvent.OnLiveEventPopupClicked C_Macro.RunMacroText C_Macro.SetMacroExecuteLineCallback
C_Map.OpenWorldMap C_NamePlate.SetNamePlateSize C_NamePlateManager.SetNamePlateHitTestInsets C_Navigation.GetNearestPartyMemberToken
C_PaperDollInfo.CancelTemporaryEnchantment C_PartyInfo.ConfirmConvertToRaid C_PartyInfo.ConfirmReadyCheck C_PartyInfo.ConvertToParty
C_PartyInfo.ConvertToRaid C_PartyInfo.DemoteAssistant C_PartyInfo.DoCountdown C_PartyInfo.DoReadyCheck C_PartyInfo.PromoteToAssistant
C_PartyInfo.PromoteToLeader C_PartyInfo.SetEveryoneIsAssistant C_PartyInfo.SetInstanceAbandonVoteResponse C_PartyInfo.SetLootMethod
C_PartyInfo.SetRestrictPings C_PartyInfo.StartInstanceAbandonVote C_PartyInfo.UninviteUnit C_Ping.SendMacroPing C_Ping.TogglePingListener
C_PingSecure.ClearHitTestPingInfo C_PingSecure.CreateFrame C_PingSecure.DisplayError C_PingSecure.GetTargetPingReceiver
C_PingSecure.SendHitTestPing C_PingSecure.SendPlayerItemPing C_PingSecure.SendPlayerSpellCategoryPing C_PingSecure.SendPlayerSpellPing
C_PingSecure.SendUnitPing C_PingSecure.SetHitTestPingTarget C_PingSecure.SetHitTestTargetAndSendPing
C_PingSecure.SetPendingPingOffScreenCallback C_PingSecure.SetPingCooldownStartedCallback C_PingSecure.SetPingPinFrameAddedCallback
C_PingSecure.SetPingPinFrameRemovedCallback C_PingSecure.SetPingPinFrameScreenClampStateUpdatedCallback
C_PingSecure.SetPingRadialWheelCreatedCallback C_PingSecure.SetSendMacroPingCallback C_PingSecure.SetTogglePingListenerCallback
C_PlayerInteractionManager.InteractUnit C_PlayerInteractionManager.ReopenInteraction C_PvP.JoinBattlefield C_PvP.SetPVP
C_PvP.SetWarModeDesired C_PvP.TogglePVP C_PvP.ToggleWarMode C_RecentAllies.TryRequestRecentAlliesData C_RecruitAFriend.ClaimActivityReward
C_RecruitAFriend.ClaimNextReward C_RecruitAFriend.GenerateRecruitmentLink C_RecruitAFriend.RemoveRAFRecruit
C_RecruitAFriend.RequestUpdatedRecruitmentInfo C_ReportSystem.SendReport C_Roleset.ApplyRolesetFilters C_SecureTransfer.AcceptTrade
C_SecureTransfer.Cancel C_SecureTransfer.CompleteHousingPurchase C_SecureTransfer.CompleteHousingVCPurchase
C_SecureTransfer.GetHousingPurchaseCost C_SecureTransfer.GetHousingPurchaseQuantity C_SecureTransfer.GetHousingVCPurchaseProductID
C_SecureTransfer.GetMailReceiveInfo C_SecureTransfer.GetMailSendInfo C_SecureTransfer.GetTradePartner C_SecureTransfer.SendMail
C_SecureTransfer.ShouldShowTradeOfferWarning C_SecureTransfer.ShouldShowTradeRMTWarning C_SecureTransfer.TakeMailMoney
C_SettingsUtil.OpenSettingsPanel C_SocialRestrictions.IsAgeVerificationRestrictedMinor C_Spell.CancelAutoRepeatSpell
C_Spell.CancelItemTempEnchantment C_Spell.CancelSpellByID C_Spell.PlaceTargetingSpellAtCursor C_SplashScreen.SendSplashScreenActionLaunchedTelem
C_SplashScreen.SendSplashScreenCloseTelem C_Texture.SetURLTexture C_TradeInfo.AddTradeMoney C_TradeInfo.PickupTradeMoney
C_TradeInfo.SetTradeMoney C_TransmogOutfitInfo.AddNewOutfit C_Tutorial.SendTutorialStartButtonTelem C_UnitAuras.AddAuraSound
C_UnitAuras.CancelAuraByInstanceID C_UnitAuras.SetGroupBuffVisualAlerts C_UnitAuras.SetHiddenGroupBuffs C_WowSurvey.OpenSurvey
CancelOpenCheckout ClearOutage ClearRaidMarker CloseCheckout CopyToClipboard CreateSecureDelegate DeleteCursorItem DropCursorMoney
FocusUnit LaunchURL OpenCheckout OutageDetected PickupPlayerMoney PlaceRaidMarker RemoveRaidTargets ReportPlayerIsPVPAFK
SendSubscriptionInterstitialResponse SetForbidden SetPassThroughButtons SetPreferredGamepadInteractTarget SetPropagateKeyboardInput
SetPropagateMouseClicks SetPropagateMouseMotion SetRaidTarget SetUseGBuffer SetZoom SitStandOrDescendStart TargetToggle TargetUnit
ToggleSit UnitSetRole UnitSetRoleEnum secretunwrap settablesecurity'''.split()
# frame methods in that list: a call on any frame is recorded too
RESTRICTED_METHODS = [n for n in RESTRICTED_FUNCS if '.' not in n and n.startswith('Set') and n[3:4].isupper()
                      and n not in ('SetRaidTarget', 'SetForbidden')] + ['SetForbidden']

RESTRICT = r'''
restricted = {}
local function recorder(name) return function() restricted[#restricted + 1] = name end end
-- events: the client refuses them and fires ADDON_ACTION_FORBIDDEN (the "blocked from an action" popup)
local FORBID = {} for _, e in ipairs({ %s }) do FORBID[e] = true end
local function guardRegister(self, e) if FORBID[e] then forbidden[#forbidden + 1] = e return end self.ev[e] = true end
local METHODS = {} for _, m in ipairs({ %s }) do METHODS[m] = true end
local orig = NewObject
function NewObject(...)
  local o = orig(...)
  o.RegisterEvent = guardRegister
  o.RegisterUnitEvent = function(self, e) guardRegister(self, e) end
  for m in pairs(METHODS) do o[m] = recorder(m) end
  return o
end
for _, name in ipairs({ %s }) do
  local ns, fn = name:match("^([%%w_]+)%%.([%%w_]+)$")
  if ns then _G[ns] = _G[ns] or {} rawset(_G[ns], fn, recorder(name)) else _G[name] = recorder(name) end
end
''' % (', '.join('"%s"' % e for e in RESTRICTED_EVENTS),
       ', '.join('"%s"' % m for m in RESTRICTED_METHODS), ', '.join('"%s"' % f for f in RESTRICTED_FUNCS))


class World:
    """One game session: client, secrets, restricted API, the four addon files, login."""

    def __init__(self, cls='PRIEST', setup='', db=None, login=True, after_load=''):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute(MOCK)
        self.lua.execute(SECRETS)
        self.lua.execute(GAME)
        self.lua.execute(RESTRICT)
        self.lua.execute('units.player.class = "%s"' % cls)
        if db is not None:
            self.lua.execute('BonhommeHUDDB = ' + db)
        if setup:
            self.lua.execute(setup)
        self.lua.execute('NS = {}')
        for name in FILES:
            self.lua.execute('local f = assert(loadstring(..., "@%s")); f("BonhommeHUD", NS)' % name, SRC[name])
        if after_load:
            self.lua.execute(after_load)
        if login:
            for e in ('ADDON_LOADED', 'PLAYER_LOGIN', 'PLAYER_ENTERING_WORLD'):
                self.fire(e, 'BonhommeHUD')
            self.play(6)

    def fire(self, e, *a): self.lua.globals().fire(e, *a)
    def play(self, s): self.lua.globals().play(s)
    def frame(self, dt=0.02): self.lua.globals().frame(dt)
    def run(self, code): self.lua.execute(code)
    def ev(self, expr): return self.lua.eval(expr)
    def slash(self, t): self.lua.eval('function(m) SlashCmdList["BONHOMMEHUD"](m) end')(t)
    def said(self, t): return bool(self.lua.globals().said(t))
    def clear(self): self.lua.execute('printed = {}')
    def visible(self, label): return bool(self.lua.globals().visible(label))
    def fill(self, label): return self.lua.globals().fill(label)
    def text(self, label): return self.lua.globals().timetext(label)
    def shot(self, dur=1.8): self.lua.globals().shot(dur)
    def fault(self):    # any error line from the swing code, in any version's wording
        return self.said('stopped after an error') or self.said('stopped after repeated errors') or self.said('hit an error')
    def left(self, k): return self.ev('NS.Swing.Left(NS.Swing.T.%s)' % k)
    def wand_left(self): return self.left('ranged' if V193 else 'wand')

    def wand_on(self):
        self.fire('START_AUTOREPEAT_SPELL')

    def swing(self, dur, kind=0):
        self.fire('PLAYER_SWING', dur, kind)


def section(title, only=None):
    if only is not None and only != V193:
        print('== %s  (skipped: only for %s)' % (title, '1.9.3 and later' if only else '1.9.2'))
        return False
    print('== ' + title)
    return True


print('BonhommeHUD %s, Swing.lua %s' % (VERSION, 'on PLAYER_SWING (1.9.3 and later)' if V193 else 'on the Shoot cast (1.9.2)'))

# ------------------------------------------------------------------------------------------------ 0. the mock is honest
section('0. the mock secrets and restricted API behave like the client, so the checks below can fail')
x = World(login=False)
check('a secret number reports type "number"', x.ev('type(secret(1.8))'), 'number')
check('comparing a secret with a number raises', x.ev('(pcall(function() return secret(1.8) <= 0 end))'), False)
check('arithmetic on a secret raises', x.ev('(pcall(function() return secret(1.8) - 1 end))'), False)
check('math.max on a secret raises', x.ev('(pcall(math.max, 0, secret(1.8)))'), False)
check('string.format accepts a secret and gives a secret', x.ev('type(string.format("%.1f", secret(1.8)))'), 'string')
check('issecretvalue sees it', x.ev('issecretvalue(secret(1.8))'), True)
x.run('local f = CreateFrame("Frame") f:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED") f:RegisterEvent("MINIMAP_PING") TargetUnit("target")')
check('restricted events and functions are refused and recorded', (x.ev('#forbidden'), x.ev('#restricted')), (2, 1))

# ------------------------------------------------------------------------------------------------ 1. the wand, plain
if section('1. the wand bar: a shot starts it, it counts down, it stops'):
    w = World()
    check('nothing on screen before a shot', w.visible('WAND'), False)
    w.wand_on(); w.shot(1.8); w.frame()
    check('a shot shows the wand bar', w.visible('WAND'), True)
    check('it starts at 1.8 s', near(w.wand_left(), 1.8 - 0.02, 1e-3), True)
    w.play(0.5)
    check('half a second later it reads 1.3', w.text('WAND'), '1.3')
    check('and is a little over a quarter full', 0.25 < (w.fill('WAND') or 0) < 0.32, True)
    w.play(1.4)
    check('ready: the number is gone and the bar is full', (w.text('WAND'), near(w.fill('WAND'), 1, 1e-3)), ('', True))
    w.shot(1.8); w.frame()
    check('the next shot starts it again from empty', (w.fill('WAND') or 1) < 0.05, True)
    w.fire('STOP_AUTOREPEAT_SPELL'); w.play(1.0)
    if V193:
        check('Shoot stopped mid-shot: the bar still finishes that shot', w.visible('WAND'), True)
    w.play(2.5)
    check('and is gone a moment after it', w.visible('WAND'), False)
    check('no error said at any point', w.fault(), False)

# ------------------------------------------------------------------------------------------------ 2. secrets
if section('2. secret values in combat (the client may make your own stats secret: SecretWhenUnitStatsRestricted)'):
    w = World()
    w.wand_on(); w.run('statsSecret = true'); w.frame(); w.frame()
    check('secret movement speed: the wand bar keeps running', w.fault(), False)
    w = World()
    w.wand_on(); w.run('statsSecret = true'); w.shot(1.8); w.play(0.5)
    check('secret wand speed: the shot is still timed', (w.fault(), w.visible('WAND')), (False, True))
    if V193:
        w = World()
        w.wand_on(); w.run('statsSecret = true')
        w.fire('PLAYER_SWING', w.ev('secret(1.8)'), 2); w.play(0.1)
        left = w.wand_left()
        check('a secret swing duration with secret stats: no error, and timed at the last speed seen (1.8) or not at all',
              (w.fault(), left == 0 or near(left, 1.7, 2e-3)), (False, True))
        w.run('statsSecret = false'); w.shot(1.8); w.play(0.5)
        check('and the next plain shot is timed again', w.text('WAND'), '1.3')
        w = World(cls='PALADIN')
        w.fire('PLAYER_ENTER_COMBAT')
        w.fire('PLAYER_SWING', w.ev('secret(3.6)'), 0); w.play(0.5)
        check('paladin: a secret swing duration falls back to the weapon speed (3.6), counts down', (w.fault(), w.text('SWING')), (False, '3.1'))
        w.fire('PLAYER_SWING', 3.6, w.ev('secret(0)')); w.frame()
        check('a secret swing type is dropped, no error', w.fault(), False)
        w.run('inRange = secret(false, "boolean")'); w.play(0.5)
        check('a secret range answer: no error, bar not dimmed', (w.fault(), w.ev('bar("SWING").alpha') > 0.99), (False, True))
        # the coordinator's first question: what if issecretvalue itself refuses a secret?
        w = World(cls='PALADIN', setup='issecretvalueMode = "throws"')
        w.fire('PLAYER_ENTER_COMBAT'); w.run('statsSecret = true')
        w.fire('PLAYER_SWING', w.ev('secret(3.6)'), 0); w.play(0.5)
        check('issecretvalue throwing on a secret: counted as secret, no error', w.fault(), False)
        w.run('statsSecret = false'); w.swing(3.6); w.play(0.5)
        check('and the next swing is timed (3.1 left)', w.text('SWING'), '3.1')
        check('the secret test was really asked', w.ev('issecretvalueCalls') > 0, True)

# ------------------------------------------------------------------------------------------------ 3. melee
if section('3. melee: weapon swap, haste, dual wield, stop', only=True):
    w = World(cls='PALADIN')
    w.fire('PLAYER_ENTER_COMBAT'); w.swing(3.6); w.play(1.0)
    check('paladin two-hander: 3.6 s swing, 2.6 left after 1 s', w.text('SWING'), '2.6')
    check('no off-hand bar with a two-hander', w.visible('OFF HAND'), False)
    # haste: a 20% haste buff halfway through keeps the part already done
    w = World(cls='PALADIN')
    w.fire('PLAYER_ENTER_COMBAT'); w.swing(3.0); w.play(1.5)
    done = 'NS.Swing.T.mh.dur > 0 and (1 - NS.Swing.Left(NS.Swing.T.mh) / NS.Swing.T.mh.dur)'
    before = w.ev(done)
    w.run('mh = 2.4'); w.fire('UNIT_ATTACK_SPEED', 'player')
    check('haste up mid-swing: half done stays half done, now of 2.4 s', (near(w.ev(done), before, 1e-6), w.ev('NS.Swing.T.mh.dur')), (True, 2.4))
    w.play(0.3); before = w.ev(done)
    w.run('mh = 3.0'); w.fire('UNIT_ATTACK_SPEED', 'player')
    check('haste gone again: the part done stays done, now of 3.0 s', (near(w.ev(done), before, 1e-6), w.ev('NS.Swing.T.mh.dur')), (True, 3.0))
    before = w.ev(done)
    w.run('mh = 1.0'); w.fire('UNIT_ATTACK_SPEED', 'target')
    check("someone else's attack speed changes nothing", (near(w.ev(done), before, 1e-6), w.ev('NS.Swing.T.mh.dur')), (True, 3.0))
    w.run('mh = 3.0')
    w.play(2.0)
    check('and the swing still ends and waits for the next one (no number)', w.text('SWING'), '')
    # weapon swap mid-swing: the swing restarts at the new weapon's speed
    w = World(cls='PALADIN')
    w.fire('PLAYER_ENTER_COMBAT'); w.swing(3.6); w.play(1.0)
    w.run('mh = 2.6'); w.fire('PLAYER_EQUIPMENT_CHANGED', 16, True); w.fire('WEAPON_SLOT_CHANGED'); w.frame()
    check('weapon swap mid-swing: restarts at the new speed, once (2.6)', near(w.left('mh'), 2.6 - 0.02, 2e-3), True)
    w.play(1.0)
    check('and counts down from there', w.text('SWING'), '1.6')
    # dual wield
    w = World(cls='WARRIOR', setup='mh, oh = 2.6, 1.8')
    w.fire('PLAYER_ENTER_COMBAT'); w.swing(2.6, 0); w.play(0.3)
    check('dual wield: the off-hand bar waits for an off-hand swing', w.visible('OFF HAND'), False)
    w.swing(1.8, 1); w.play(0.5)
    check('off-hand swing: its own bar, its own speed (1.3 left)', (w.visible('OFF HAND'), w.text('OFF HAND')), (True, '1.3'))
    check('main hand unaffected (1.8 left)', w.text('SWING'), '1.8')
    w.swing(1.8, 1); w.frame()
    check('an off-hand swing restarts only the off hand', (near(w.left('oh'), 1.78, 2e-3), w.text('SWING')), (True, '1.8'))
    w.run('oh = nil'); w.fire('PLAYER_EQUIPMENT_CHANGED', 17, False); w.fire('UNIT_ATTACK_SPEED', 'player'); w.play(1.0)
    check('off hand taken off: its bar goes', w.visible('OFF HAND'), False)
    w.fire('PLAYER_LEAVE_COMBAT'); w.play(3.0)
    check('auto-attack off: the swing bar is gone a few seconds later', w.visible('SWING'), False)
    check('no error said through all of it', w.fault(), False)

# ------------------------------------------------------------------------------------------------ 4. melee to wand
if section('4. melee then wand in one fight (hunter: both bars on)', only=True):
    w = World(cls='HUNTER', setup='mh, rs, wand = 2.9, 2.8, 2.8')
    w.fire('PLAYER_ENTER_COMBAT'); w.swing(2.9); w.play(0.5)
    check('melee swing timed', w.text('SWING'), '2.4')
    w.fire('PLAYER_LEAVE_COMBAT'); w.wand_on(); w.fire('PLAYER_SWING', 2.8, 2); w.play(0.5)
    check('then Auto Shot: the ranged bar runs (2.3 left)', (w.visible('RANGED'), w.text('RANGED')), (True, '2.3'))
    w.play(3.0)
    check('the melee bar goes once the swing it was timing is done', w.visible('SWING'), False)
    check('the ranged bar stays while Auto Shot is on', w.visible('RANGED'), True)
    check('no error', w.fault(), False)

# ------------------------------------------------------------------------------------------------ 5. zoning, dying, reload
if section('5. zoning, dying and /reload with a swing or shot in flight'):
    w = World()
    w.wand_on(); w.shot(1.8); w.play(0.3)
    w.fire('PLAYER_ENTERING_WORLD'); w.play(10)
    check('zoned mid-wand and nothing since: no bar hanging on screen after 10 s', w.visible('WAND'), False)
    w = World()
    w.wand_on(); w.shot(1.8); w.play(0.3)
    w.fire('PLAYER_DEAD'); w.play(10)
    check('died mid-wand and nothing since: no bar hanging on screen after 10 s', w.visible('WAND'), False)
    # /reload: a fresh Lua state while the client keeps shooting (no new START_AUTOREPEAT_SPELL arrives)
    w = World()
    w.shot(1.8); w.play(0.5)
    check('after /reload mid-wand, the next shot shows the bar', w.visible('WAND'), True)
    if V193:
        w = World(cls='PALADIN')
        w.swing(3.6); w.play(1.0)
        check('after /reload mid-fight, the next swing shows the swing bar, counting', (w.visible('SWING'), w.text('SWING')), (True, '2.6'))
        # the same reload, but everything hidden from the first frame: no speed read before the fight, no duration
        w = World(cls='WARRIOR', setup='mh, oh = 2.6, 1.8 statsSecret = true')
        w.fire('PLAYER_ENTER_COMBAT')
        w.fire('PLAYER_SWING', w.ev('secret(2.6)'), 0); w.play(2.6)
        w.fire('PLAYER_SWING', w.ev('secret(2.6)'), 0); w.play(0.5)
        check('after /reload mid-fight with every speed hidden, the second swing times the bar from the gap',
              (w.fault(), near(w.ev('NS.Swing.T.mh.dur'), 2.6, 0.03)), (False, True))
    check('no error', w.fault(), False)

# ------------------------------------------------------------------------------------------------ 6. switches
if section('6. /bhud wand and /bhud swing off and on fifty times: nothing left behind'):
    w = World()
    before = (w.ev('#frames'), w.ev('#created'), w.ev('onupdates()'), w.ev('listening("PLAYER_SWING")'), w.ev('listening("UNIT_SPELLCAST_SUCCEEDED")'))
    for _ in range(50):
        w.slash('wand off'); w.frame(); w.slash('wand on'); w.frame()
        w.slash('swing off'); w.slash('swing on'); w.slash('wand test'); w.frame()
    after = (w.ev('#frames'), w.ev('#created'), w.ev('onupdates()'), w.ev('listening("PLAYER_SWING")'), w.ev('listening("UNIT_SPELLCAST_SUCCEEDED")'))
    check('no new frame, texture, OnUpdate or event listener after 50 rounds', after, before)
    w.slash('wand on'); w.play(9); w.wand_on(); w.shot(1.8); w.play(0.5)
    check('and the wand bar still times a shot', w.text('WAND'), '1.3')
    w.slash('wand off'); w.shot(1.8); w.play(0.2)
    check('wand off: a shot draws nothing', w.visible('WAND'), False)
    w.run('combat = true'); w.slash('wand on'); w.slash('wand test'); w.slash('wand off'); w.slash('wand on'); w.run('combat = false')
    moved = w.ev('(function() local t = {} for _, f in ipairs(created) do if f.movedInCombat and f.name and f.name:find("^ElvUF") then t[#t + 1] = f.name end end return table.concat(t, ",") end)()')
    check('switching in combat never moves an ElvUI frame', moved, '')
    check('no error', w.fault(), False)

# ------------------------------------------------------------------------------------------------ 7. saved switches
if section('7. the saved switches survive a reload and hold only plain values'):
    w = World()
    w.slash('wand off')
    def dump(world):
        return world.ev(r'''(function()
          local out = {}
          local function walk(t, p, depth)
            for k, v in pairs(t) do
              local tk, tv = type(k), type(v)
              if issecretvalue(v) or issecretvalue(k) then out[#out + 1] = p .. tostring(k) .. "=SECRET"
              elseif tv == "table" and depth < 3 then walk(v, p .. tostring(k) .. ".", depth + 1)
              else out[#out + 1] = p .. tostring(k) .. "=" .. tv end
            end
          end
          walk(BonhommeHUDDB.swing or {}, "", 0)
          table.sort(out) return table.concat(out, " ")
        end)()''')
    # simplest faithful copy: serialise with string.format in Lua, then load it in the new world
    ser = w.ev(r'''(function()
      local function s(v) if type(v) == "table" then local o = {} for k, x in pairs(v) do o[#o + 1] = "[" .. string.format("%q", tostring(k)) .. "]=" .. s(x) end return "{" .. table.concat(o, ",") .. "}"
        elseif type(v) == "string" then return string.format("%q", v) else return tostring(v) end end
      return s(BonhommeHUDDB.swing)
    end)()''')
    # numeric keys come back as strings in that copy; the switches use string keys only, which this keeps honest
    r = World(db='{ trimmed = true, swing = ' + ser + ' }')
    r.wand_on(); r.shot(1.8); r.play(0.5)
    check('wand off, /reload: still off (a shot draws nothing)', r.visible('WAND'), False)
    r.slash('wand on'); r.shot(1.8); r.play(0.5)
    check('wand on again after the reload: a shot is timed', r.text('WAND'), '1.3')
    s = World()
    s.run('statsSecret = true'); s.wand_on(); s.shot(1.8); s.play(1.0); s.slash('wand'); s.slash('wand off'); s.slash('wand on')
    check('a session full of secret values saves none of them', 'SECRET' in dump(s), False)
    kinds = set(re.findall(r'=(\w+)', dump(s)))
    check('the saved switches hold only booleans, numbers and strings', kinds <= {'boolean', 'number', 'string'}, True)

# ------------------------------------------------------------------------------------------------ 8. after an error
if section('8. after an error: do the bars come back, and does /bhud wand tell the truth'):
    # one error in one event, then nothing wrong again
    w = World()
    if V193:
        w.run('local h = NS.Swing.handlers.PLAYER_SWING local once = true NS.Swing.handlers.PLAYER_SWING = function(...) if once then once = false error("one bad frame") end return h(...) end')
    else:
        w.run('local h = NS.Swing.handlers.UNIT_SPELLCAST_SUCCEEDED local once = true NS.Swing.handlers.UNIT_SPELLCAST_SUCCEEDED = function(...) if once then once = false error("one bad frame") end return h(...) end')
    w.wand_on(); w.shot(1.8); w.frame()
    check('a one-off error is said in chat', w.fault(), True)
    w.shot(1.8); w.play(0.5)
    check('after a one-off error, the next shot still draws the bar', (w.visible('WAND'), w.text('WAND')), (True, '1.3'))
    check('the rest of the addon still answers', (w.clear(), w.slash('status'), w.said('BonhommeHUD'))[2], True)
    # an error that keeps happening (a bug in the drawing code): the bars stop, and the commands tell the truth
    w = World()
    w.run('ORIG_UPDATE = NS.Swing.Update NS.Swing.Update = function() error("drawing bug") end')
    w.wand_on(); w.shot(1.8); w.play(1.0)
    check('a drawing bug that never goes away is said in chat', w.fault(), True)
    w.clear(); w.play(5)
    check('and not on every frame (no chat spam)', w.ev('#printed'), 0)
    check('the bars are off the screen, not frozen on it', w.visible('WAND'), False)
    w.clear(); w.slash('wand')
    check('once the bars stop, /bhud wand status says so', w.said('stopped'), True)
    w.clear(); w.slash('wand test'); w.frame()
    claimed = w.said('showing'); w.play(10)
    check('once the bars stop, /bhud wand test does not claim to show them', claimed, False)
    check('and leaves no frozen bar on screen', w.visible('WAND'), False)
    ok = w.ev('(pcall(SlashCmdList.BONHOMMEHUD, "wand test"))') and w.ev('(pcall(SlashCmdList.BONHOMMEHUD, "wand"))')
    check('after an error, /bhud wand and /bhud wand test raise no Lua error of their own', ok, True)
    # the bug goes away (it was one bad patch, a broken payload, a fight that ended): can you get the bars back?
    w.run('NS.Swing.Update = ORIG_UPDATE')
    ok = w.ev('(pcall(SlashCmdList.BONHOMMEHUD, "wand on"))')
    w.wand_on(); w.shot(1.8); w.play(0.5)
    check('once the bars stop, /bhud wand on starts them again without a /reload', (ok, w.visible('WAND'), w.text('WAND')), (True, True, '1.3'))

# ------------------------------------------------------------------------------------------------ 9. the client's rules, in the source
section('9. the client restrictions, over a whole session and in the source')
w = World(cls='PALADIN')
for c in ('help', 'status', 'swing', 'swing on', 'swing off', 'swing auto', 'swing test', 'wand', 'wand on', 'wand off',
          'wand auto', 'wand test', 'cast', 'cast apply', 'cast undo'):
    w.slash(c)
w.fire('PLAYER_ENTER_COMBAT'); w.run('combat = true'); w.swing(3.6); w.play(1); w.run('statsSecret = true'); w.swing(3.6); w.play(1)
w.fire('PLAYER_LEAVE_COMBAT'); w.run('combat = false statsSecret = false'); w.wand_on(); w.shot(); w.play(1)
w.fire('PLAYER_ENTERING_WORLD'); w.play(6); w.fire('PLAYER_DEAD'); w.play(1)
check('a whole session calls no restricted function (HasRestrictions in the client docs)', w.ev('table.concat(restricted, ",")'), '')
check('and registers no restricted event', w.ev('table.concat(forbidden, ",")'), '')


def code_only(src):
    src = re.sub(r'--\[(=*)\[.*?\]\1\]', '', src, flags=re.S)
    return '\n'.join(line.split('--', 1)[0] for line in src.split('\n'))


hits = []
for n in sorted(os.listdir(ADDON)):
    if not n.endswith('.lua'):
        continue
    code = code_only(open(os.path.join(ADDON, n), encoding='utf-8').read())
    for name in RESTRICTED_FUNCS + RESTRICTED_EVENTS:
        if re.search(r'(?<![\w.])' + re.escape(name) + r'(?!\w)', code):
            hits.append('%s:%s' % (n, name))
check('no BonhommeHUD file names a restricted function or event in code', hits, [])
swing_code = code_only(SWING_SRC)
if V193:
    check('Swing.lua 1.9.3+: no spell cast event, so no spell ID or unit token is ever compared',
          re.findall(r'UNIT_SPELLCAST_\w+', swing_code), [])
    unit_handlers = re.findall(r'function handlers\.(UNIT_\w+)\(unit\)\s*\n?\s*if unit ~= "player"', swing_code)
    check('every UNIT_ event handler filters on "player" first', sorted(set(unit_handlers)) == sorted(set(re.findall(r'function handlers\.(UNIT_\w+)', swing_code))), True)

# ------------------------------------------------------------------------------------------------ 10. absurd payloads
if section('10. absurd PLAYER_SWING payloads: no error, and the next real swing still works', only=True):
    w = World(cls='PALADIN')
    w.fire('PLAYER_ENTER_COMBAT')
    for dur, kind in ((None, 0), (3.6, None), ('3.6', 0), (3.6, '0'), (-1, 0), (0, 0), (3.6, 7), (3.6, -1), (1e9, 0)):
        w.fire('PLAYER_SWING', dur, kind); w.frame()
    w.run('NaN = 0/0'); w.fire('PLAYER_SWING', w.ev('NaN'), 0); w.frame()
    w.fire('PLAYER_SWING', w.ev('math.huge'), 0); w.frame()
    check('garbage durations and types: no error', w.fault(), False)
    w.swing(3.6); w.play(1.0)
    check('then a real swing: 2.6 left after 1 s', w.text('SWING'), '2.6')
    for _ in range(500):
        w.swing(3.6)
    w.play(0.5)
    check('500 swings in one frame: still one bar, still counting (3.1)', w.text('SWING'), '3.1')

# ------------------------------------------------------------------------------------------------ 11. defaults by class and spec
if section('11. which bars a class gets by default', only=True):
    for cls, melee, wand in (('PRIEST', False, True), ('MAGE', False, True), ('WARLOCK', False, True), ('PALADIN', True, False),
                             ('SHAMAN', True, False), ('WARRIOR', True, False), ('ROGUE', True, False), ('HUNTER', True, True)):
        w = World(cls=cls)
        check('%s: swing bar %s, wand bar %s' % (cls.lower(), 'on' if melee else 'off', 'on' if wand else 'off'),
              (w.ev('(NS.Swing.Wants("melee"))'), w.ev('(NS.Swing.Wants("ranged"))')), (melee, wand))
    w = World(cls='PALADIN', setup='spec = { role = "HEALER", stat = 4 }')
    check('holy paladin on Forever (no global GetSpecialization): melee bar off by default', w.ev('(NS.Swing.Wants("melee"))'), False)
    w = World(cls='PALADIN', setup='spec = { role = "HEALER", stat = 4 } GetSpecialization = C_SpecializationInfo.GetSpecialization GetSpecializationInfo = C_SpecializationInfo.GetSpecializationInfo')
    check('holy paladin where the global exists: melee bar off by default', w.ev('(NS.Swing.Wants("melee"))'), False)

# ------------------------------------------------------------------------------------------------ 12. one shot, two signals
if section('12. the wand bar fed by the shot and by the ranged swing: no double start, no flicker', only=True):
    w = World()
    w.wand_on(); w.shot(1.8); w.play(0.9)
    half = w.fill('WAND')
    w.lua.globals().fire('UNIT_SPELLCAST_SUCCEEDED', 'player', 'Cast-3-0-0-5019-0', 5019, 1); w.frame()
    check('a late Shoot cast for the same shot does not restart the bar', abs((w.fill('WAND') or 0) - half) < 0.05, True)
    seen = []
    w.shot(1.8)
    for _ in range(20):
        w.frame(); seen.append((w.visible('WAND'), round(w.fill('WAND') or 0, 3)))
    check('the bar never blinks out during a shot', all(v for v, _ in seen), True)
    check('and only ever fills forward', all(b[1] >= a[1] for a, b in zip(seen, seen[1:])), True)

# ------------------------------------------------------------------------------------------------ 13. which signal a wand shot comes as
# 1.9.2 starts the wand bar on the Shoot cast, 1.9.3 on the game's ranged swing only. On Entropic, with
# the game's own Ranged swing bar shown in Edit Mode, that bar fills once per wand shot, so Forever does send
# PLAYER_SWING Ranged for a wand and 1.9.3 needs nothing else.
if section('13. a wand shot the client reports one way only'):
    if not V193:
        w = World()
        w.wand_on()
        w.lua.globals().shot(1.8, True, False); w.play(0.5)   # the Shoot cast only
        check('a wand shot the game reports only as a Shoot cast starts the bar', w.text('WAND'), '1.3')
    else:
        w = World()
        w.wand_on()
        w.lua.globals().shot(1.8, False, True); w.play(0.5)   # the ranged swing only
        check('a wand shot the game reports only as a ranged swing starts the bar', w.text('WAND'), '1.3')

# ------------------------------------------------------------------------------------------------ 14. moving between versions
if section('14. updating and reverting between 1.9.2 and 1.9.3'):
    if V193:
        w = World(db='{ trimmed = true, swing = { v = 3, melee = false, wand = false } }')
        check('a 1.9.2 table with the wand off: 1.9.3 says at login which bars are on', w.said('1.9.3: the swing bars are back') and w.said('wand bar'), True)
    else:
        w = World(db='{ trimmed = true, swing = { v = 4, cls = { PRIEST = { ranged = false } } } }')
        check('a 1.9.3 table with the wand off keeps it off after a revert to 1.9.2', w.ev('BonhommeHUDDB.swing.wand'), False)

# ------------------------------------------------------------------------------------------------ the end
print('%d checks, %d failed, %d known defects%s' % (len(res) + len(known_hit), res.count(False), len(known_hit),
      (', %d fixed: delete them from KNOWN' % len(fixed)) if fixed else ''))
sys.exit(0 if all(res) else 1)
