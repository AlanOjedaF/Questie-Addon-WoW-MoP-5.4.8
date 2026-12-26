setfenv(1,QuestieMoPEnv);local T=MoPXML.T
T["QuestieWorldMapButtonTemplate"]={t="Button",mixin={"QuestieWorldMapButtonMixin"},a={{"motionScriptsWhileDisabled",true}},sz={32,32},HighlightTexture={"Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight","ADD"},ly={
 {"BACKGROUND",0,{t="Texture",pk="Background",a={{"file","Interface\\Minimap\\UI-Minimap-Background"}},sz={25,25},an={{"TOPLEFT",nil,nil,2,-4}}}},
 {"ARTWORK",0,{t="Texture",pk="Icon",a={{"file","Interface\\Addons\\Questie\\Icons\\questie"}},sz={22,22},an={{"TOPLEFT",nil,nil,6,-5}}}},
 {"OVERLAY",0,{t="Texture",pk="IconOverlay",a={{"hidden",true}},an={{"TOPLEFT","$parent.Icon",nil,0,0},{"BOTTOMRIGHT","$parent.Icon",nil,0,0}}}},
 {"OVERLAY",1,{t="Texture",pk="Border",a={{"file","Interface\\Minimap\\MiniMap-TrackingBorder"}},sz={54,54},an={{"TOPLEFT",nil,nil,0,0}}}},
 {"OVERLAY",2,{t="Texture",pk="ActiveTexture",a={{"file","Interface\\Minimap\\UI-Minimap-ZoomButton-Toggle"},{"alphaMode","ADD"},{"hidden",true},{"setAllPoints",true}}}}},sc={
 {"OnLoad",m="OnLoad"},
 {"OnMouseDown",m="OnMouseDown"},
 {"OnMouseUp",m="OnMouseUp"},
 {"OnClick",m="OnClick"},
 {"OnEnter",m="OnEnter"},
 {"OnLeave",g="GameTooltip_Hide"},
 {"OnHide",m="OnHide"}}}
T["QuestieJourneyMapButtonTemplate"]={t="Button",inh={"QuestieWorldMapButtonTemplate"},mixin={"QuestieJourneyMapButtonMixin"}}
