local LibAbsorb = LibStub and LibStub:GetLibrary("AbsorbsMonitor-1.0", true);
local HealComm  = LibStub and LibStub:GetLibrary("LibHealComm-4.0", true);
if ( not LibAbsorb or not HealComm ) then
	DEFAULT_CHAT_FRAME:AddMessage("|cffbaf5aeUnitFrameLayers|r: faltan AbsorbsMonitor-1.0 o LibHealComm-4.0.", 1, 0.5, 0);
	return;
end

if ( type(GetPowerBarColor) ~= "function" ) then
	function GetPowerBarColor(powerType)
		return PowerBarColor and PowerBarColor[powerType];
	end
end

if ( type(UnitGetIncomingHeals) ~= "function" ) then

function UnitGetIncomingHeals(unit, healer)
	if not ( unit and HealComm ) then
		return;
	end

	if ( healer ) then
		return HealComm:GetCasterHealAmount(UnitGUID(healer), HealComm.CASTED_HEALS, GetTime() + 5);
	else
		return HealComm:GetHealAmount(UnitGUID(unit), HealComm.ALL_HEALS, GetTime() + 5);
	end
end

function UnitGetTotalAbsorbs(unit)
	if not ( unit and LibAbsorb ) then
		return;
	end

	return LibAbsorb.Unit_Total(UnitGUID(unit));
end

function UnitGetTotalHealAbsorbs(unit)
	return;
end

end

local function UnitFrameUtil_UpdateFillBarBase(frame, realbar, previousTexture, bar, amount, barOffsetXPercent)

	local _, maxValue = realbar:GetMinMaxValues();
	if ( not amount or amount <= 0 or not maxValue or maxValue <= 0 ) then
		bar:Hide();
		if ( bar.overlay ) then
			bar.overlay:Hide();
		end
		return previousTexture;
	end
	local barOffsetX = 0;
	if ( barOffsetXPercent ) then
		local realbarSizeX = realbar:GetWidth();
		barOffsetX = realbarSizeX * barOffsetXPercent;
	end
	bar:SetPoint("TOPLEFT", previousTexture, "TOPRIGHT", barOffsetX, 0);
	bar:SetPoint("BOTTOMLEFT", previousTexture, "BOTTOMRIGHT", barOffsetX, 0);
	local totalWidth, totalHeight = realbar:GetSize();
	local _, totalMax = realbar:GetMinMaxValues();
	local barSize = (amount / totalMax) * totalWidth;

	if ( barSize > totalWidth ) then barSize = totalWidth; end
	if ( barSize < 1 ) then barSize = 1; end
	bar:SetWidth(barSize);
	bar:Show();

	if ( bar.overlay ) then
		bar.overlay:SetTexCoord(0, barSize / bar.overlay.tileSize, 0, totalHeight / bar.overlay.tileSize);
		bar.overlay:Show();
	end
	return bar;
end

local function UnitFrameUtil_UpdateFillBar(frame, previousTexture, bar, amount, barOffsetXPercent)
	return UnitFrameUtil_UpdateFillBarBase(frame, frame.healthbar, previousTexture, bar, amount, barOffsetXPercent);
end

local MAX_INCOMING_HEAL_OVERFLOW = 1.0;
local function UnitFrameHealPredictionBars_Update(frame)
	if ( not frame.myHealPredictionBar ) then
		return;
	end
	local _, maxHealth = frame.healthbar:GetMinMaxValues();
	local health = frame.healthbar:GetValue();
	if ( maxHealth <= 0 ) then
		return;
	end
	local myIncomingHeal = UnitGetIncomingHeals(frame.unit, "player") or 0;
	local allIncomingHeal = UnitGetIncomingHeals(frame.unit) or 0;
	local totalAbsorb = UnitGetTotalAbsorbs(frame.unit) or 0;
	local myCurrentHealAbsorb = 0;

	if ( frame.healAbsorbBar ) then
		myCurrentHealAbsorb = UnitGetTotalHealAbsorbs(frame.unit) or 0;

		if ( health < myCurrentHealAbsorb ) then
			frame.overHealAbsorbGlow:Show();
			myCurrentHealAbsorb = health;
		else
			frame.overHealAbsorbGlow:Hide();
		end
	end

	if ( health - myCurrentHealAbsorb + allIncomingHeal > maxHealth * MAX_INCOMING_HEAL_OVERFLOW ) then
		allIncomingHeal = maxHealth * MAX_INCOMING_HEAL_OVERFLOW - health + myCurrentHealAbsorb;
	end
	local otherIncomingHeal = 0;

	if ( allIncomingHeal >= myIncomingHeal ) then
		otherIncomingHeal = allIncomingHeal - myIncomingHeal;
	else
		myIncomingHeal = allIncomingHeal;
	end

	local overAbsorb = false;
	if ( health - myCurrentHealAbsorb + allIncomingHeal + totalAbsorb >= maxHealth or health + totalAbsorb >= maxHealth ) then
		if ( totalAbsorb > 0 ) then
			overAbsorb = true;
		end
		if ( allIncomingHeal > myCurrentHealAbsorb ) then
			totalAbsorb = max(0,maxHealth - (health - myCurrentHealAbsorb + allIncomingHeal));
		else
			totalAbsorb = max(0,maxHealth - health);
		end
	end

	if ( overAbsorb ) then
		frame.overAbsorbGlow:Show();
	else
		frame.overAbsorbGlow:Hide();
	end
	local healthTexture = frame.healthbar:GetStatusBarTexture();
	local myCurrentHealAbsorbPercent = 0;
	local healAbsorbTexture = nil;
	if ( frame.healAbsorbBar ) then
		myCurrentHealAbsorbPercent = myCurrentHealAbsorb / maxHealth;

		if ( myCurrentHealAbsorb > allIncomingHeal ) then
			local shownHealAbsorb = myCurrentHealAbsorb - allIncomingHeal;
			local shownHealAbsorbPercent = shownHealAbsorb / maxHealth;
			healAbsorbTexture = UnitFrameUtil_UpdateFillBar(frame, healthTexture, frame.healAbsorbBar, shownHealAbsorb, -shownHealAbsorbPercent);

			if ( allIncomingHeal > 0 ) then
				frame.healAbsorbBarLeftShadow:Hide();
			else
				frame.healAbsorbBarLeftShadow:SetPoint("TOPLEFT", healAbsorbTexture, "TOPLEFT", 0, 0);
				frame.healAbsorbBarLeftShadow:SetPoint("BOTTOMLEFT", healAbsorbTexture, "BOTTOMLEFT", 0, 0);
				frame.healAbsorbBarLeftShadow:Show();
			end

			if ( totalAbsorb > 0 ) then
				frame.healAbsorbBarRightShadow:SetPoint("TOPLEFT", healAbsorbTexture, "TOPRIGHT", -8, 0);
				frame.healAbsorbBarRightShadow:SetPoint("BOTTOMLEFT", healAbsorbTexture, "BOTTOMRIGHT", -8, 0);
				frame.healAbsorbBarRightShadow:Show();
			else
				frame.healAbsorbBarRightShadow:Hide();
			end
		else
			frame.healAbsorbBar:Hide();
			frame.healAbsorbBarLeftShadow:Hide();
			frame.healAbsorbBarRightShadow:Hide();
		end
    end

	local incomingHealTexture = UnitFrameUtil_UpdateFillBar(frame, healthTexture, frame.myHealPredictionBar, myIncomingHeal, -myCurrentHealAbsorbPercent);

	if (myIncomingHeal > 0) then
		incomingHealTexture = UnitFrameUtil_UpdateFillBar(frame, incomingHealTexture, frame.otherHealPredictionBar, otherIncomingHeal);
	else
		incomingHealTexture = UnitFrameUtil_UpdateFillBar(frame, healthTexture, frame.otherHealPredictionBar, otherIncomingHeal, -myCurrentHealAbsorbPercent);
	end

	local appendTexture = nil;
	if ( healAbsorbTexture ) then

		appendTexture = healAbsorbTexture;
	else

		appendTexture = incomingHealTexture;
	end
	UnitFrameUtil_UpdateFillBar(frame, appendTexture, frame.totalAbsorbBar, totalAbsorb)
end

local function LibEventCallback(self, event, ... )
    local arg1, arg2, arg3, arg4, arg5 = ...;
    if ( not self.unit) then
        return;
    end

	if ( event == "EffectApplied" and arg3 == UnitGUID(self.unit) ) then
		UnitFrameHealPredictionBars_Update(self);
	elseif ( arg1 == UnitGUID(self.unit) ) then
		if ( event == "UnitUpdated" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "EffectRemoved" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "UnitCleared" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "AreaCreated" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "AreaCleared" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "COMPACT_UNIT_FRAME_UNIT_AURA" ) then
			UnitFrameHealPredictionBars_Update(self);
		end
	elseif ( arg5 == UnitGUID(self.unit) ) then
		if ( event == "HealComm_HealUpdated" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "HealComm_HealStarted" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "HealComm_HealDelayed" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "HealComm_HealStopped" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "HealComm_ModifierChanged" ) then
			UnitFrameHealPredictionBars_Update(self);
		elseif ( event == "HealComm_GUIDDisappeared" ) then
			UnitFrameHealPredictionBars_Update(self);
		end
	end
end

local function UnitFrame_RegisterCallback(self)
	LibAbsorb.RegisterCallback(self, "EffectApplied", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "EffectUpdated", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "EffectRemoved", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "UnitUpdated", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "UnitCleared", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "AreaCreated", LibEventCallback, self);
	LibAbsorb.RegisterCallback(self, "AreaCleared", LibEventCallback, self);

	HealComm.RegisterCallback(self, "HealComm_HealStarted", LibEventCallback, self);
	HealComm.RegisterCallback(self, "HealComm_HealUpdated", LibEventCallback, self);
	HealComm.RegisterCallback(self, "HealComm_HealDelayed", LibEventCallback, self);
	HealComm.RegisterCallback(self, "HealComm_HealStopped", LibEventCallback, self);
	HealComm.RegisterCallback(self, "HealComm_ModifierChanged", LibEventCallback, self);
	HealComm.RegisterCallback(self, "HealComm_GUIDDisappeared", LibEventCallback, self);
end

local function UnitFrameLayer_Initialize(self, myHealPredictionBar, otherHealPredictionBar, totalAbsorbBar, totalAbsorbBarOverlay,
	overAbsorbGlow, overHealAbsorbGlow, healAbsorbBar, healAbsorbBarLeftShadow, healAbsorbBarRightShadow, myManaCostPredictionBar)

	self.myHealPredictionBar = myHealPredictionBar;
	self.otherHealPredictionBar = otherHealPredictionBar
	self.totalAbsorbBar = totalAbsorbBar;
	self.totalAbsorbBarOverlay = totalAbsorbBarOverlay;
	self.overAbsorbGlow = overAbsorbGlow;
	self.overHealAbsorbGlow = overHealAbsorbGlow;
	self.healAbsorbBar = healAbsorbBar;
	self.healAbsorbBarLeftShadow = healAbsorbBarLeftShadow;
	self.healAbsorbBarRightShadow = healAbsorbBarRightShadow;
	self.myManaCostPredictionBar = myManaCostPredictionBar;

	if ( self.myManaCostPredictionBar ) then
		self.myManaCostPredictionBar:Hide();
	end

    self.myHealPredictionBar:ClearAllPoints();

    self.otherHealPredictionBar:ClearAllPoints();

    self.totalAbsorbBar:ClearAllPoints();

    self.totalAbsorbBar.overlay = self.totalAbsorbBarOverlay;
    self.totalAbsorbBarOverlay:SetAllPoints(self.totalAbsorbBar);
    self.totalAbsorbBarOverlay.tileSize = 32;

    self.overAbsorbGlow:ClearAllPoints();
	self.overAbsorbGlow:SetWidth(16);
    self.overAbsorbGlow:SetPoint("TOPLEFT", self.healthbar, "TOPRIGHT", -7, 0);
    self.overAbsorbGlow:SetPoint("BOTTOMLEFT", self.healthbar, "BOTTOMRIGHT",  -7, 0);

    self.healAbsorbBar:ClearAllPoints();
    self.healAbsorbBar:SetTexture("Interface\\RaidFrame\\Absorb-Fill", true, true);

    self.overHealAbsorbGlow:ClearAllPoints();
    self.overHealAbsorbGlow:SetPoint("BOTTOMRIGHT", self.healthbar, "BOTTOMLEFT", 7, 0);
    self.overHealAbsorbGlow:SetPoint("TOPRIGHT", self.healthbar, "TOPLEFT", 7, 0);

    self.healAbsorbBarLeftShadow:ClearAllPoints();

    self.healAbsorbBarRightShadow:ClearAllPoints();

    UnitFrame_RegisterCallback(self);

	UnitFrameHealPredictionBars_Update(self);
end

local function UnitFrameHealPredictionBars_UpdateMax(self)
	if ( not self.myHealPredictionBar ) then
		return;
	end
	UnitFrameHealPredictionBars_Update(self);
end

local UFL_ORDEN = {
	"PlayerFrame", "TargetFrame", "FocusFrame",
	"PartyMemberFrame1", "PartyMemberFrame2", "PartyMemberFrame3", "PartyMemberFrame4",
};

local UFL_FRAMES = {};
for _, n in ipairs(UFL_ORDEN) do UFL_FRAMES[n] = true; end

local function UFL_Wanted(self)
	if ( not self or not self.GetName ) then return false; end
	local name = self:GetName();
	if ( not name or not UFL_FRAMES[name] ) then return false; end

	if ( not self.healthbar ) then return false; end
	return true;
end

SLASH_UFLAYERS1 = "/uflayers";
SlashCmdList["UFLAYERS"] = function()
	DEFAULT_CHAT_FRAME:AddMessage("|cffbaf5aeUnitFrameLayers|r  capas por marco:");
	for _, name in ipairs(UFL_ORDEN) do
		local f = _G[name];
		local estado;
		if ( not f ) then
			estado = "|cff888888el marco no existe|r";
		elseif ( f.myHealPredictionBar ) then
			estado = "|cff00ff99puestas|r";
		else
			estado = "|cffffcc00todavia no|r (se ponen en el primer evento del marco)";
		end
		DEFAULT_CHAT_FRAME:AddMessage("   " .. name .. ": " .. estado);
	end
end

hooksecurefunc("UnitFrameHealthBar_Update", function(statusbar, unit)

	UnitFrameHealPredictionBars_Update(statusbar:GetParent());
end);

hooksecurefunc("UnitFrame_Update", function(self, isParty)
	UnitFrameHealPredictionBars_UpdateMax(self);
	UnitFrameHealPredictionBars_Update(self);
end);

hooksecurefunc("UnitFrame_OnEvent", function(self, event, ...)

	if ( not UFL_Wanted(self) ) then return; end

	if ( not self.myHealPredictionBar ) then

		CreateFrame("Frame", nil, self, "StatusBarHealPredictionTemplate");
		local thisName = self:GetName();

		UnitFrameLayer_Initialize(self, _G[thisName.."FrameMyHealPredictionBar"], _G[thisName.."FrameOtherHealPredictionBar"],
									_G[thisName.."TotalAbsorbBar"], _G[thisName.."TotalAbsorbBarOverlay"],
									_G[thisName.."FrameOverAbsorbGlow"], _G[thisName.."OverHealAbsorbGlow"],
									_G[thisName.."HealAbsorbBar"], _G[thisName.."HealAbsorbBarLeftShadow"],
									_G[thisName.."HealAbsorbBarRightShadow"], _G[thisName.."FrameManaCostPredictionBar"]);
	end

	UnitFrameHealPredictionBars_Update(self);
end)

local UFL_Events = CreateFrame("Frame");
UFL_Events:RegisterEvent("UNIT_MAXHEALTH");
UFL_Events:SetScript("OnEvent", function(self, event, unit)
	if ( type(unit) ~= "string" ) then return; end

	for _, name in ipairs(UFL_ORDEN) do
		local f = _G[name];
		if ( f and f.myHealPredictionBar and f.unit == unit ) then
			UnitFrameHealPredictionBars_Update(f);
		end
	end
end);
