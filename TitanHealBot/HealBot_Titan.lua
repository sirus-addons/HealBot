TITAN_HEALBOT_ID="HealBot"

local thb_ver=nil
local thb_tt=nil
local L = LibStub("AceLocale-3.0"):GetLocale("Titan", true)

function TitanPanelHealBotButton_OnLoad(self)
	thb_ver = HealBot_RetVersion()
    thb_tt = HEALBOT_OPTIONS_TITLE or "HealBot"
    self.registry = {
      id = TITAN_HEALBOT_ID,
      menuText = TITAN_HEALBOT_ID,
      version = thb_ver,
      buttonTextFunction = "HealBot_Titan_GetButtonText",
      category = "Interface",
      tooltipTitle = thb_tt,
      tooltipTextFunction = "HealBot_Titan_GetTooltipText",
  	  icon = "Interface\\AddOns\\TitanHealBot\\Images\\HealBot",
      iconWidth = 16,
		savedVariables = {
			ShowIcon = 1,
			ShowLabelText = 1,
			ShowColoredText = 1,
	  	}
    };
    
    HealBot_Titan_Installed(TITAN_HEALBOT_ID)
end

function HealBot_Titan_GetTooltipText()
    return HEALBOT_TITAN_TOOLTIP;
end

function HealBot_Titan_GetButtonText()
    if not HealBot_PlayerName then return TitanUtils_GetNormalText("HealBot") end
    local label = TitanGetVar(TITAN_HEALBOT_ID, "ShowLabelText")
    local prefix = label and TitanUtils_GetNormalText("HealBot: ") or ""
    if HealBot_Config.DisableHealBot==1 then
        return prefix..TitanUtils_GetNormalText(DISABLED or HEALBOT_WORD_OFF)
    end
    local target, amount = HealBot_Titan_Check()
    if target then
        if TitanGetVar(TITAN_HEALBOT_ID, "ShowColoredText") then
            return prefix..TitanUtils_GetHighlightText(target.." +")..TitanUtils_GetGreenText(amount)
        end
        return prefix..TitanUtils_GetNormalText(target.." +"..amount)
    end
    return label and "HealBot" or ""
end

local info = {}
local currentLevel=0
local HealBot_Titan_Bars_List = {}
local HealBot_Titan_EmergencyFilter_List = {}
local HealBot_Titan_ExtraSort_List = {}
local barOptions = {
    {"SelfHeals", "SelfHeals"},
    {"GroupHeals", "GroupHeals"},
    {"TankHeals", "TankHeals"},
    {"EmergencyHeals", "EmergencyHeals"},
    {"PetHeals", "PetHeals"},
    {"MyTargetsList", "ShowMyTargetsList"},
    {"FocusBar", "SetFocusBar"},
    {"VehicleHeals", "VehicleHeals"},
}
function TitanPanelRightClickMenu_PrepareHealBotMenu()
 if HealBot_PlayerName then
  HealBot_Titan_Bars_List = {
      HEALBOT_OPTIONS_SELFHEALS,
      HEALBOT_OPTIONS_GROUPHEALS,
      HEALBOT_OPTIONS_TANKHEALS,
      HEALBOT_OPTIONS_EMERGENCYHEALS,
      HEALBOT_OPTIONS_PETHEALS,
      HEALBOT_OPTIONS_MYTARGET,
      HEALBOT_FOCUS,
      HEALBOT_VEHICLE,
      }
  
  HealBot_Titan_EmergencyFilter_List = {
      HEALBOT_CLASSES_ALL,
      HEALBOT_DRUID,
      HEALBOT_HUNTER,
      HEALBOT_MAGE,
      HEALBOT_PALADIN,
      HEALBOT_PRIEST,
      HEALBOT_ROGUE,
      HEALBOT_SHAMAN,
      HEALBOT_WARLOCK,
      HEALBOT_WARRIOR,
      HEALBOT_DEATHKNIGHT,
      HEALBOT_CLASSES_MELEE,
      HEALBOT_CLASSES_RANGES,
      HEALBOT_CLASSES_HEALERS,
      HEALBOT_CLASSES_CUSTOM,
      HEALBOT_MONK,
      }

  HealBot_Titan_ExtraSort_List = {
      HEALBOT_SORTBY_NAME,
      HEALBOT_SORTBY_CLASS,
      HEALBOT_SORTBY_GROUP,
      HEALBOT_SORTBY_MAXHEALTH,
      }
  
  if UIDROPDOWNMENU_MENU_LEVEL == 1 then
    TitanPanelRightClickMenu_AddTitle(TITAN_HEALBOT_ID.." "..thb_ver) --TitanPlugins[TITAN_HEALBOT_ID].menuText)
    TitanPanelRightClickMenu_AddSpacer();
        
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_TITAN_SMARTCAST
	info.func = HealBot_Titan_ToggleSmartCast;
    info.checked = HealBot_Config.SmartCast==1
    info.value = HealBot_Config.SmartCast;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)

    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_TITAN_MONITORBUFFS
	info.func = HealBot_Titan_ToggleMonitorBuffs;
    info.checked = HealBot_Config.BuffWatch==1
    info.value = HealBot_Config.BuffWatch;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_TITAN_MONITORDEBUFFS
	info.func = HealBot_Titan_ToggleMonitorDebuffs;
    info.checked = HealBot_Config.DebuffWatch==1
    info.value = HealBot_Config.DebuffWatch;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
    TitanPanelRightClickMenu_AddSpacer();

    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_OPTIONS_TAB_SKIN;
	info.hasArrow = 1;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_OPTIONS_ALERTLEVEL;
	info.hasArrow = 1;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_TITAN_SHOWBARS;
	info.hasArrow = 1;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_TITAN_EXTRABARS;
	info.hasArrow = 1;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
	TitanPanelRightClickMenu_AddSpacer()	

	TitanPanelRightClickMenu_AddToggleIcon(TITAN_HEALBOT_ID)
	TitanPanelRightClickMenu_AddToggleLabelText(TITAN_HEALBOT_ID)
	TitanPanelRightClickMenu_AddToggleColoredText(TITAN_HEALBOT_ID)

    TitanPanelRightClickMenu_AddSpacer()	
        
    for x,_ in pairs(info) do
      info[x]=nil
    end
	info.text = HEALBOT_OPTIONS_DISABLEHEALBOT;
	info.func = HealBot_Titan_ToggleDisable;
    info.checked = HealBot_Config.DisableHealBot==1
    info.value = HealBot_Config.DisableHealBot;
	UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
	TitanPanelRightClickMenu_AddCommand(L["TITAN_PANEL_MENU_HIDE"], TITAN_HEALBOT_ID, TITAN_PANEL_MENU_FUNC_HIDE)
    
    local x=HealBot_Comms_ReportVer()
    if x then
        TitanPanelRightClickMenu_AddSpacer()	
        TitanPanelRightClickMenu_AddTitle("Version "..x)
        TitanPanelRightClickMenu_AddTitle("is available at")
        TitanPanelRightClickMenu_AddTitle("github.com/sirus-addons/HealBot")
    end
    
  elseif UIDROPDOWNMENU_MENU_LEVEL == 2 then
    if UIDROPDOWNMENU_MENU_VALUE == HEALBOT_OPTIONS_TAB_SKIN then
        TitanPanelRightClickMenu_AddTitle(HEALBOT_OPTIONS_TAB_SKIN, UIDROPDOWNMENU_MENU_LEVEL);
        for i in pairs (Healbot_Config_Skins.Skins) do
            for x,_ in pairs(info) do
                info[x]=nil
            end
            info.text = Healbot_Config_Skins.Skins[i];
            info.func = HealBot_Titan_SkinUpdate;
            info.value = Healbot_Config_Skins.Skins[i];
            if Healbot_Config_Skins.Skins[i]==Healbot_Config_Skins.Current_Skin then info.checked=true; end
            UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
        end
    elseif UIDROPDOWNMENU_MENU_VALUE == HEALBOT_OPTIONS_ALERTLEVEL then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_OPTIONS_ALERTLEVEL, UIDROPDOWNMENU_MENU_LEVEL);
      
      currentLevel=ceil((Healbot_Config_Skins.AlertLevel[Healbot_Config_Skins.Current_Skin]*100)/5)*5
      if currentLevel>100 then currentLevel=100; end
      if currentLevel<5 then currentLevel=5; end

      for i=100, 5, -5 do
        for x,_ in pairs(info) do
          info[x]=nil
        end
        info.text = i;
        info.func = HealBot_Titan_AlertLevelUpdate;
        info.value = i;
        if i==currentLevel then info.checked=true; end
        UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
      end

    elseif UIDROPDOWNMENU_MENU_VALUE == HEALBOT_TITAN_SHOWBARS then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_TITAN_SHOWBARS, UIDROPDOWNMENU_MENU_LEVEL);
    
      for i=1, getn(HealBot_Titan_Bars_List), 1 do
        for x,_ in pairs(info) do
          info[x]=nil
        end
        info.text = HealBot_Titan_Bars_List[i];
        info.func = HealBot_Titan_BarsUpdate;
        info.checked = HealBot_Titan_BarsChecked(i)
        info.value = i
        info.keepShownOnClick = 1;
        UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
      end

    elseif UIDROPDOWNMENU_MENU_VALUE == HEALBOT_TITAN_EXTRABARS then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_TITAN_EXTRABARS, UIDROPDOWNMENU_MENU_LEVEL);

      for x,_ in pairs(info) do
        info[x]=nil
      end
	  info.text = HEALBOT_OPTIONS_EMERGFILTER;
	  info.hasArrow = 1;
	  UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
      for x,_ in pairs(info) do
        info[x]=nil
      end
	  info.text = HEALBOT_OPTIONS_EMERGFILTERGROUPS;
	  info.hasArrow = 1;
	  UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    
      for x,_ in pairs(info) do
        info[x]=nil
      end
	  info.text = HEALBOT_OPTIONS_EXTRASORT;
	  info.hasArrow = 1;
      UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL)
    end
  elseif UIDROPDOWNMENU_MENU_LEVEL == 3 then
    if UIDROPDOWNMENU_MENU_VALUE == HEALBOT_OPTIONS_EMERGFILTER then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_OPTIONS_EMERGFILTER, UIDROPDOWNMENU_MENU_LEVEL);
    

      
      for i=1, getn(HealBot_Titan_EmergencyFilter_List), 1 do
        for x,_ in pairs(info) do
          info[x]=nil
        end
        info.text = HealBot_Titan_EmergencyFilter_List[i];
        info.func = HealBot_Titan_EFUpdate;
        if i==Healbot_Config_Skins.EmergIncMonitor[Healbot_Config_Skins.Current_Skin] then info.checked = true; end
        info.value = i;
        UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
      end
      
    elseif UIDROPDOWNMENU_MENU_VALUE == HEALBOT_OPTIONS_EMERGFILTERGROUPS then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_OPTIONS_EMERGFILTERGROUPS, UIDROPDOWNMENU_MENU_LEVEL);
      
      for i=1, 8, 1 do
        for x,_ in pairs(info) do
          info[x]=nil
        end
        info.text = HEALBOT_OPTIONS_GROUPHEALS.." "..i;
        info.func = HealBot_Titan_ExtraGroupsUpdate;
        info.value = i
        info.keepShownOnClick = 1;
        info.checked=HealBot_Titan_ExtraGroupsChecked(i)
        UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
      end

    elseif UIDROPDOWNMENU_MENU_VALUE == HEALBOT_OPTIONS_EXTRASORT then
      TitanPanelRightClickMenu_AddTitle(HEALBOT_OPTIONS_EXTRASORT, UIDROPDOWNMENU_MENU_LEVEL);
          
      for i=1, getn(HealBot_Titan_ExtraSort_List), 1 do
        for x,_ in pairs(info) do
          info[x]=nil
        end
        info.text = HealBot_Titan_ExtraSort_List[i];
        info.func = HealBot_Titan_ESUpdate;
        if i==Healbot_Config_Skins.ExtraOrder[Healbot_Config_Skins.Current_Skin] then info.checked = true; end
        info.value = i;
        UIDropDownMenu_AddButton(info, UIDROPDOWNMENU_MENU_LEVEL);
      end
    end
  end
 end
end

local function ToggleOption(control, current, onClick)
    control:SetChecked(current ~= 1)
    onClick(control)
    TitanPanelButton_UpdateButton(TITAN_HEALBOT_ID)
end

function HealBot_Titan_ToggleDisable()
    ToggleOption(HealBot_Options_DisableHealBot, HealBot_Config.DisableHealBot, HealBot_Options_DisableHealBot_OnClick)
end

function HealBot_Titan_ToggleSmartCast()
    ToggleOption(HealBot_Options_EnableSmartCast, HealBot_Config.SmartCast, HealBot_Options_EnableSmartCast_OnClick)
end

function HealBot_Titan_ToggleMonitorBuffs()
    ToggleOption(HealBot_Options_MonitorBuffs, HealBot_Config.BuffWatch, HealBot_Options_MonitorBuffs_OnClick)
end

function HealBot_Titan_ToggleMonitorDebuffs()
    ToggleOption(HealBot_Options_MonitorDebuffs, HealBot_Config.DebuffWatch, HealBot_Options_MonitorDebuffs_OnClick)
end

function HealBot_Titan_BarsChecked(i)
    return Healbot_Config_Skins[barOptions[i][2]][Healbot_Config_Skins.Current_Skin]==1
end

function HealBot_Titan_BarsUpdate(self)
    local setting = barOptions[self.value]
    local key = "HealBot_Options_"..setting[1]
    local current = Healbot_Config_Skins[setting[2]][Healbot_Config_Skins.Current_Skin]
    ToggleOption(_G[key], current, _G[key.."_OnClick"])
end

function HealBot_Titan_AlertLevelUpdate(self)
    HealBot_Options_AlertLevel:SetValue(self.value/100)
end

function HealBot_Titan_SkinUpdate(self)
    HealBot_Options_Set_Current_Skin(self.value)
end

function HealBot_Titan_EFUpdate(self)
    Healbot_Config_Skins.EmergIncMonitor[Healbot_Config_Skins.Current_Skin]=self.value
    HealBot_Options_EmergencyFilter_Refresh()
    HealBot_setOptions_Timer(60)
end

function HealBot_Titan_ExtraGroupsChecked(i)
    return Healbot_Config_Skins.ExtraIncGroup[Healbot_Config_Skins.Current_Skin][i]
end

function HealBot_Titan_ExtraGroupsUpdate(self)
    local id = self.value
    local control = _G["HealBot_Options_EFGroup"..id]
    control:SetChecked(not HealBot_Titan_ExtraGroupsChecked(id))
    HealBot_Options_EFGroup_OnClick(control, id)
end

function HealBot_Titan_ESUpdate(self)
    Healbot_Config_Skins.ExtraOrder[Healbot_Config_Skins.Current_Skin]=self.value
    HealBot_Options_ExtraSort_Refresh()
    Delay_RecalcParty=3
end

function TitanPanelHealBotButton_OnClick(self, button)
  if button=="LeftButton" and HealBot_PlayerName then
    HealBot_ToggleOptions()
  end
end
