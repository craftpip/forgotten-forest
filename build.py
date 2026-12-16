#!/usr/bin/env python3
"""Builds ForgottenForest.rbxlx from the Lua sources in src/.

Phase 0 isolation note: ROOT is this file's own directory and OUT is a
file inside it, so building this copy can never write into the original
sprint-slide project. The output was renamed from SprintSlide.rbxlx.
No gameplay code was changed for Phase 0.
"""

import pathlib
import xml.etree.ElementTree

ROOT = pathlib.Path(__file__).resolve().parent
OUT = ROOT / "ForgottenForest.rbxlx"

client_src = (ROOT / "src" / "MovementClient.client.lua").read_text()
server_src = (ROOT / "src" / "MapSetup.server.lua").read_text()

for name, src in (("client", client_src), ("server", server_src)):
    if "]]>" in src:
        raise SystemExit(f"{name} source contains a CDATA terminator")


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


def service(referent, class_name, name, extra=""):
    return f"""
	<Item class="{class_name}" referent="{referent}">
		<Properties>
			<string name="Name">{name}</string>{extra}
		</Properties>"""


workspace_children = (
    # Safety net far below the runtime terrain (MapSetup generates the real
    # ground); only seen if terrain generation ever fails.
    part("RBX10", "Underlay", (400, 2, 400), (0, -5, 0))
    # Square spawn box: flat 24x24 platform, top at y=2. Terrain outside is
    # generated at runtime by MapSetup.server.lua and meets it at y=0.
    + part("RBX11", "SpawnLocation", (24, 2, 24), (0, 1, 0))
)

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
		</Properties>
	</Item>
	<Item class="ServerScriptService" referent="RBX3">
		<Properties>
			<string name="Name">ServerScriptService</string>
		</Properties>
		<Item class="Script" referent="RBX30">
			<Properties>
				<string name="Name">MapSetup</string>
				<ProtectedString name="Source"><![CDATA[{server_src}]]></ProtectedString>
			</Properties>
		</Item>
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
