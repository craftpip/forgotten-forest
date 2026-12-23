#!/usr/bin/env python3
"""Builds ForgottenForest.rbxlx from the Lua sources in src/.

Isolation: ROOT is this file's own directory and OUT is a file inside
it, so building this copy can never write into the original
sprint-slide project.

Phase 1: the build now also embeds the shared/server modules:
  ReplicatedStorage.Shared.Config.RunConfig        (ModuleScript)
  ReplicatedStorage.Shared.Utilities.Validate      (ModuleScript)
  ReplicatedStorage.Shared.Utilities.RunStateMachine (ModuleScript)
  ReplicatedStorage.Remotes.MovementState          (RemoteEvent, empty)
  ServerScriptService.Services.GameRunService      (ModuleScript)
  ServerScriptService.Services.MovementStateService (ModuleScript)
  ServerScriptService.Services.WorldGenerationService (ModuleScript, Phase 3)
  ServerScriptService.ServerBootstrap              (Script)
  ReplicatedStorage.DevSettings                    (Folder; optional
                                                     WorldSeedOverride attribute)
Phase 4 adds DayCycle/SurvivalMath (Shared utilities), TimeService +
SurvivalService (Services), and TimeClient (StarterPlayerScripts).
Phase 3 retired MapSetup (fixed world + climb tower + scoreboard);
WorldGenerationService replaces it. MovementClient keeps its place/name.
"""

import pathlib
import xml.etree.ElementTree

ROOT = pathlib.Path(__file__).resolve().parent
OUT = ROOT / "ForgottenForest.rbxlx"


def read_src(relpath):
    src = (ROOT / "src" / relpath).read_text()
    if "]]>" in src:
        raise SystemExit(f"{relpath} source contains a CDATA terminator")
    return src


client_src = read_src("MovementClient.client.lua")
run_config_src = read_src("Shared/Config/RunConfig.lua")
validate_src = read_src("Shared/Utilities/Validate.lua")
run_state_machine_src = read_src("Shared/Utilities/RunStateMachine.lua")
worldgen_util_src = read_src("Shared/Utilities/WorldGen.lua")
day_cycle_src = read_src("Shared/Utilities/DayCycle.lua")
survival_math_src = read_src("Shared/Utilities/SurvivalMath.lua")
game_run_src = read_src("Server/GameRunService.lua")
movement_state_src = read_src("Server/MovementStateService.lua")
world_gen_service_src = read_src("Server/WorldGenerationService.lua")
time_service_src = read_src("Server/TimeService.lua")
survival_service_src = read_src("Server/SurvivalService.lua")
time_client_src = read_src("TimeClient.client.lua")
item_defs_src = read_src("Shared/Config/ItemDefinitions.lua")
inventory_math_src = read_src("Shared/Utilities/InventoryMath.lua")
inventory_service_src = read_src("Server/InventoryService.lua")
interaction_service_src = read_src("Server/InteractionService.lua")
inventory_client_src = read_src("InventoryClient.client.lua")
campfire_math_src = read_src("Shared/Utilities/CampfireMath.lua")
resource_service_src = read_src("Server/ResourceService.lua")
campfire_service_src = read_src("Server/CampfireService.lua")
campfire_client_src = read_src("CampfireClient.client.lua")
combat_math_src = read_src("Shared/Utilities/CombatMath.lua")
animal_service_src = read_src("Server/AnimalService.lua")
combat_service_src = read_src("Server/CombatService.lua")
perception_math_src = read_src("Shared/Utilities/PerceptionMath.lua")
stalker_service_src = read_src("Server/StalkerService.lua")
encounter_service_src = read_src("Server/EncounterService.lua")
horror_client_src = read_src("HorrorClient.client.lua")
recipe_defs_src = read_src("Shared/Config/RecipeDefinitions.lua")
building_defs_src = read_src("Shared/Config/BuildingDefinitions.lua")
crafting_math_src = read_src("Shared/Utilities/CraftingMath.lua")
crafting_service_src = read_src("Server/CraftingService.lua")
building_service_src = read_src("Server/BuildingService.lua")
build_client_src = read_src("BuildClient.client.lua")
craft_client_src = read_src("CraftClient.client.lua")
farming_math_src = read_src("Shared/Utilities/FarmingMath.lua")
fishing_service_src = read_src("Server/FishingService.lua")
campaign_math_src = read_src("Shared/Utilities/CampaignMath.lua")
loot_defs_src = read_src("Shared/Config/LootDefinitions.lua")
loot_service_src = read_src("Server/LootService.lua")
map_client_src = read_src("MapClient.client.lua")
quest_service_src = read_src("Server/QuestService.lua")
quest_client_src = read_src("QuestClient.client.lua")
weather_math_src = read_src("Shared/Utilities/WeatherMath.lua")
weather_service_src = read_src("Server/WeatherService.lua")
weather_client_src = read_src("WeatherClient.client.lua")
merchant_service_src = read_src("Server/MerchantService.lua")
merchant_client_src = read_src("MerchantClient.client.lua")
class_defs_src = read_src("Shared/Config/ClassDefinitions.lua")
class_math_src = read_src("Shared/Utilities/ClassMath.lua")
class_service_src = read_src("Server/ClassService.lua")
class_client_src = read_src("ClassClient.client.lua")
settings_client_src = read_src("SettingsClient.client.lua")
raid_service_src = read_src("Server/RaidService.lua")
dungeon_service_src = read_src("Server/DungeonService.lua")
bootstrap_src = read_src("Server/ServerBootstrap.server.lua")


def cframe(x, y, z):
    return (
        "<CoordinateFrame name=\"CFrame\">"
        f"<X>{x}</X><Y>{y}</Y><Z>{z}</Z>"
        "<R00>1</R00><R01>0</R01><R02>0</R02>"
        "<R10>0</R10><R11>1</R11><R12>0</R12>"
        "<R20>0</R20><R21>0</R21><R22>1</R22>"
        "</CoordinateFrame>"
    )


def part(referent, name, size, pos, anchored=True):
    sx, sy, sz = size
    return f"""
		<Item class="Part" referent="{referent}">
			<Properties>
				<string name="Name">{name}</string>
				<Vector3 name="size"><X>{sx}</X><Y>{sy}</Y><Z>{sz}</Z></Vector3>
				{cframe(*pos)}
				<bool name="Anchored">{"true" if anchored else "false"}</bool>
			</Properties>
		</Item>"""


def script_item(referent, class_name, name, src):
    return f"""
			<Item class="{class_name}" referent="{referent}">
				<Properties>
					<string name="Name">{name}</string>
					<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>
				</Properties>
			</Item>"""


def folder_item(referent, name, children):
    return f"""
		<Item class="Folder" referent="{referent}">
			<Properties>
				<string name="Name">{name}</string>
			</Properties>{children}
		</Item>"""


def plain_item(referent, class_name, name):
    return f"""
			<Item class="{class_name}" referent="{referent}">
				<Properties>
					<string name="Name">{name}</string>
				</Properties>
			</Item>"""


workspace_children = (
    # Safety net far below the runtime terrain (WorldGenerationService
    # generates the real ground); only seen if generation ever fails.
    part("RBX10", "Underlay", (400, 2, 400), (0, -5, 0))
    # Square campsite spawn box: flat 24x24 platform, top at y=2. Terrain
    # outside is generated at runtime and meets it at y=0 in the clearing.
    + part("RBX11", "SpawnLocation", (24, 2, 24), (0, 1, 0))
)

shared_children = folder_item(
    "RBX21",
    "Config",
    script_item("RBX22", "ModuleScript", "RunConfig", run_config_src)
    + script_item("RBX53", "ModuleScript", "ItemDefinitions", item_defs_src)
    + script_item("RBX77", "ModuleScript", "RecipeDefinitions", recipe_defs_src)
    + script_item("RBX78", "ModuleScript", "BuildingDefinitions", building_defs_src)
    + script_item("RBX88", "ModuleScript", "LootDefinitions", loot_defs_src)
    + script_item("RBX102", "ModuleScript", "ClassDefinitions", class_defs_src),
) + folder_item(
    "RBX23",
    "Utilities",
    script_item("RBX24", "ModuleScript", "Validate", validate_src)
    + script_item("RBX25", "ModuleScript", "RunStateMachine", run_state_machine_src)
    + script_item("RBX28", "ModuleScript", "WorldGen", worldgen_util_src)
    + script_item("RBX36", "ModuleScript", "DayCycle", day_cycle_src)
    + script_item("RBX37", "ModuleScript", "SurvivalMath", survival_math_src)
    + script_item("RBX54", "ModuleScript", "InventoryMath", inventory_math_src)
    + script_item("RBX62", "ModuleScript", "CampfireMath", campfire_math_src)
    + script_item("RBX69", "ModuleScript", "CombatMath", combat_math_src)
    + script_item("RBX73", "ModuleScript", "PerceptionMath", perception_math_src)
    + script_item("RBX79", "ModuleScript", "CraftingMath", crafting_math_src)
    + script_item("RBX86", "ModuleScript", "FarmingMath", farming_math_src)
    + script_item("RBX95", "ModuleScript", "WeatherMath", weather_math_src)
    + script_item("RBX101", "ModuleScript", "CampaignMath", campaign_math_src)
    + script_item("RBX103", "ModuleScript", "ClassMath", class_math_src),
)

replicated_storage_children = (
    folder_item("RBX20", "Shared", shared_children)
    + folder_item(
        "RBX26",
        "Remotes",
        plain_item("RBX27", "RemoteEvent", "MovementState")
        + plain_item("RBX57", "RemoteEvent", "PickupItem")
        + plain_item("RBX58", "RemoteEvent", "DropItem")
        + plain_item("RBX59", "RemoteEvent", "UseItem")
        + plain_item("RBX60", "RemoteEvent", "SelectSlot")
        + plain_item("RBX65", "RemoteEvent", "HarvestNode")
        + plain_item("RBX66", "RemoteEvent", "AddCampfireFuel")
        + plain_item("RBX67", "RemoteEvent", "UpgradeCampfire")
        + plain_item("RBX72", "RemoteEvent", "Attack")
        + plain_item("RBX82", "RemoteEvent", "CraftItem")
        + plain_item("RBX83", "RemoteEvent", "PlaceStructure")
        + plain_item("RBX98", "RemoteEvent", "Trade")
        + plain_item("RBX104", "RemoteEvent", "SelectClass"),
    )
    + folder_item("RBX29", "DevSettings", "")
)

server_script_children = folder_item(
    "RBX31",
    "Services",
    script_item("RBX32", "ModuleScript", "GameRunService", game_run_src)
    + script_item("RBX33", "ModuleScript", "MovementStateService", movement_state_src)
    + script_item("RBX35", "ModuleScript", "WorldGenerationService", world_gen_service_src)
    + script_item("RBX38", "ModuleScript", "TimeService", time_service_src)
    + script_item("RBX39", "ModuleScript", "SurvivalService", survival_service_src)
    + script_item("RBX55", "ModuleScript", "InteractionService", interaction_service_src)
    + script_item("RBX56", "ModuleScript", "InventoryService", inventory_service_src)
    + script_item("RBX63", "ModuleScript", "ResourceService", resource_service_src)
    + script_item("RBX64", "ModuleScript", "CampfireService", campfire_service_src)
    + script_item("RBX70", "ModuleScript", "AnimalService", animal_service_src)
    + script_item("RBX71", "ModuleScript", "CombatService", combat_service_src)
    + script_item("RBX74", "ModuleScript", "StalkerService", stalker_service_src)
    + script_item("RBX75", "ModuleScript", "EncounterService", encounter_service_src)
    + script_item("RBX80", "ModuleScript", "CraftingService", crafting_service_src)
    + script_item("RBX81", "ModuleScript", "BuildingService", building_service_src)
    + script_item("RBX87", "ModuleScript", "FishingService", fishing_service_src)
    + script_item("RBX89", "ModuleScript", "LootService", loot_service_src)
    + script_item("RBX91", "ModuleScript", "QuestService", quest_service_src)
    + script_item("RBX93", "ModuleScript", "RaidService", raid_service_src)
    + script_item("RBX94", "ModuleScript", "DungeonService", dungeon_service_src)
    + script_item("RBX96", "ModuleScript", "WeatherService", weather_service_src)
    + script_item("RBX99", "ModuleScript", "MerchantService", merchant_service_src)
    + script_item("RBX105", "ModuleScript", "ClassService", class_service_src),
) + script_item("RBX34", "Script", "ServerBootstrap", bootstrap_src)

document = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
	<External>null</External>
	<External>nil</External>
	<Item class="Workspace" referent="RBX0">
		<Properties>
			<string name="Name">Workspace</string>
		</Properties>{workspace_children}
	</Item>
	<Item class="Lighting" referent="RBX1">
		<Properties>
			<string name="Name">Lighting</string>
		</Properties>
	</Item>
	<Item class="ReplicatedStorage" referent="RBX2">
		<Properties>
			<string name="Name">ReplicatedStorage</string>
		</Properties>{replicated_storage_children}
	</Item>
	<Item class="ServerScriptService" referent="RBX3">
		<Properties>
			<string name="Name">ServerScriptService</string>
		</Properties>{server_script_children}
	</Item>
	<Item class="StarterPlayer" referent="RBX4">
		<Properties>
			<string name="Name">StarterPlayer</string>
		</Properties>
		<Item class="StarterPlayerScripts" referent="RBX40">
			<Properties>
				<string name="Name">StarterPlayerScripts</string>
			</Properties>
			<Item class="LocalScript" referent="RBX41">
				<Properties>
					<string name="Name">MovementClient</string>
					<ProtectedString name="Source"><![CDATA[{client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX42">
				<Properties>
					<string name="Name">TimeClient</string>
					<ProtectedString name="Source"><![CDATA[{time_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX61">
				<Properties>
					<string name="Name">InventoryClient</string>
					<ProtectedString name="Source"><![CDATA[{inventory_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX68">
				<Properties>
					<string name="Name">CampfireClient</string>
					<ProtectedString name="Source"><![CDATA[{campfire_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX76">
				<Properties>
					<string name="Name">HorrorClient</string>
					<ProtectedString name="Source"><![CDATA[{horror_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX84">
				<Properties>
					<string name="Name">BuildClient</string>
					<ProtectedString name="Source"><![CDATA[{build_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX85">
				<Properties>
					<string name="Name">CraftClient</string>
					<ProtectedString name="Source"><![CDATA[{craft_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX90">
				<Properties>
					<string name="Name">MapClient</string>
					<ProtectedString name="Source"><![CDATA[{map_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX92">
				<Properties>
					<string name="Name">QuestClient</string>
					<ProtectedString name="Source"><![CDATA[{quest_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX97">
				<Properties>
					<string name="Name">WeatherClient</string>
					<ProtectedString name="Source"><![CDATA[{weather_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX100">
				<Properties>
					<string name="Name">MerchantClient</string>
					<ProtectedString name="Source"><![CDATA[{merchant_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX106">
				<Properties>
					<string name="Name">ClassClient</string>
					<ProtectedString name="Source"><![CDATA[{class_client_src}]]></ProtectedString>
				</Properties>
			</Item>
			<Item class="LocalScript" referent="RBX107">
				<Properties>
					<string name="Name">SettingsClient</string>
					<ProtectedString name="Source"><![CDATA[{settings_client_src}]]></ProtectedString>
				</Properties>
			</Item>
		</Item>
	</Item>
	<Item class="StarterGui" referent="RBX5">
		<Properties>
			<string name="Name">StarterGui</string>
		</Properties>
	</Item>
	<Item class="Players" referent="RBX6">
		<Properties>
			<string name="Name">Players</string>
		</Properties>
	</Item>
	<Item class="SoundService" referent="RBX7">
		<Properties>
			<string name="Name">SoundService</string>
		</Properties>
	</Item>
</roblox>
"""

xml.etree.ElementTree.fromstring(document)  # fail the build on malformed XML
OUT.write_text(document)
print(f"wrote {OUT} ({len(document)} bytes)")
