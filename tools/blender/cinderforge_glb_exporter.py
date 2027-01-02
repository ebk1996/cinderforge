bl_info = {
    "name": "Cinderforge GLB Exporter",
    "author": "NOVA Cinderforge",
    "version": (1, 0, 0),
    "blender": (3, 6, 0),
    "location": "File > Export",
    "description": "Export selected Blender assets as game-ready GLB files for Cinderforge",
    "category": "Import-Export",
}

import bpy
import json
import os
from bpy_extras.io_utils import ExportHelper
from bpy.props import BoolProperty, EnumProperty, StringProperty


class EXPORT_SCENE_OT_cinderforge_glb(bpy.types.Operator, ExportHelper):
    bl_idname = "export_scene.cinderforge_glb"
    bl_label = "Cinderforge GLB (.glb)"
    bl_options = {"PRESET"}

    filename_ext = ".glb"
    filter_glob: StringProperty(default="*.glb", options={"HIDDEN"})
    export_scope: EnumProperty(
        name="Export",
        items=[
            ("SELECTED", "Selected objects", "Export only selected objects"),
            ("SCENE", "Entire scene", "Export the complete scene"),
        ],
        default="SELECTED",
    )
    write_manifest: BoolProperty(
        name="Write Cinderforge manifest",
        description="Write a sidecar JSON file describing the exported asset",
        default=True,
    )

    def execute(self, context):
        objects = list(context.selected_objects) if self.export_scope == "SELECTED" else list(context.scene.objects)
        if not objects:
            self.report({"ERROR"}, "Select at least one object or choose Entire scene.")
            return {"CANCELLED"}

        filepath = bpy.path.abspath(self.filepath)
        if not filepath.lower().endswith(".glb"):
            filepath += ".glb"

        try:
            export_result = bpy.ops.export_scene.gltf(
                filepath=filepath,
                export_format="GLB",
                use_selection=(self.export_scope == "SELECTED"),
                export_apply=True,
                export_animations=True,
                export_materials="EXPORT",
                export_image_format="AUTO",
                export_cameras=False,
                export_lights=False,
            )
            if "FINISHED" not in export_result:
                raise RuntimeError("Blender glTF exporter did not finish: " + repr(export_result))
            if not os.path.isfile(filepath) or os.path.getsize(filepath) < 20:
                raise RuntimeError("Blender glTF exporter reported success but produced no valid GLB file.")
            if self.write_manifest:
                manifest = {
                    "schema": "cinderforge.asset/v1",
                    "format": "glb",
                    "source": "Blender",
                    "blender_version": bpy.app.version_string,
                    "export_scope": self.export_scope.lower(),
                    "asset_file": os.path.basename(filepath),
                    "unit_system": context.scene.unit_settings.system,
                    "meters_per_unit": context.scene.unit_settings.scale_length,
                    "object_count": len(objects),
                    "animation_exported": True,
                    "material_export": "glTF PBR",
                }
                with open(os.path.splitext(filepath)[0] + ".cforge.json", "w", encoding="utf-8") as handle:
                    json.dump(manifest, handle, indent=2)
            self.report({"INFO"}, "Cinderforge GLB exported: " + filepath)
            return {"FINISHED"}
        except Exception as exc:
            self.report({"ERROR"}, "Cinderforge export failed: " + str(exc))
            return {"CANCELLED"}


def menu_func_export(self, context):
    self.layout.operator(EXPORT_SCENE_OT_cinderforge_glb.bl_idname, text="Cinderforge GLB (.glb)")


def register():
    bpy.utils.register_class(EXPORT_SCENE_OT_cinderforge_glb)
    bpy.types.TOPBAR_MT_file_export.append(menu_func_export)


def unregister():
    bpy.types.TOPBAR_MT_file_export.remove(menu_func_export)
    bpy.utils.unregister_class(EXPORT_SCENE_OT_cinderforge_glb)


if __name__ == "__main__":
    register()
