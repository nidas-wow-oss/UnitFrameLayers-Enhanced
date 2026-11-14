local HealComm = LibStub and LibStub:GetLibrary("LibHealComm-4.0", true)
if( not HealComm ) then return end

local UNIT_EVENTS = {
	"UNIT_AURA",
	"UNIT_PET",
	"UNIT_SPELLCAST_SENT",
	"UNIT_SPELLCAST_START",
	"UNIT_SPELLCAST_SUCCEEDED",
	"UNIT_SPELLCAST_STOP",
	"UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_DELAYED",
	"UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE",
}

local descartes = {}
local nuestras  = {}

local function Envolver(nombre)
	local original = HealComm[nombre]
	if( type(original) ~= "function" ) then return end
	if( nuestras[original] ) then return end

	local function envoltura(self, unit, ...)
		if( type(unit) ~= "string" ) then
			descartes[nombre] = (descartes[nombre] or 0) + 1
			return
		end
		return original(self, unit, ...)
	end

	nuestras[envoltura] = true
	HealComm[nombre] = envoltura
end

local function Proteger()
	for _, nombre in ipairs(UNIT_EVENTS) do
		Envolver(nombre)
	end
end

Proteger()

local reaplicar = CreateFrame("Frame")
reaplicar:RegisterEvent("PLAYER_ENTERING_WORLD")
reaplicar:SetScript("OnEvent", function() Proteger() end)

SLASH_UFLFIX1 = "/uflfix"
SlashCmdList["UFLFIX"] = function()
	DEFAULT_CHAT_FRAME:AddMessage("|cffbaf5aeUnitFrameLayers|r  eventos descartados por llegar sin unidad:")
	local hubo = false
	for _, nombre in ipairs(UNIT_EVENTS) do
		local n = descartes[nombre]
		if( n ) then
			hubo = true
			DEFAULT_CHAT_FRAME:AddMessage("   " .. nombre .. ": |cffffcc00" .. n .. "|r")
		end
	end
	if( not hubo ) then
		DEFAULT_CHAT_FRAME:AddMessage("   |cff00ff99ninguno|r en esta sesion.")
	end
end
