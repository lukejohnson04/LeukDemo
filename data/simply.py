import bpy
import bmesh
import struct
import math
import os
from mathutils import Euler

file_path = bpy.path.abspath("//level.bin")
depsgraph = bpy.context.evaluated_depsgraph_get()

level_blob = bytearray()
mesh_count = 0


def get_material_texture_path(material):
    if material is None or not material.use_nodes:
        return None

    for node in material.node_tree.nodes:
        if node.type != 'TEX_IMAGE':
            continue

        image = node.image
        if image is None:
            continue

        # Blender paths may begin with //, meaning relative to the .blend file.
        absolute_path = bpy.path.abspath(image.filepath)

        # Normalize separators and remove ../ components.
        return os.path.normpath(os.path.abspath(absolute_path))

    return None


# --- MESH EXPORT (same logic as before, but write into vertex_blob) ---
for inst in depsgraph.object_instances:
    obj = inst.object
    if obj.type != 'MESH':
        continue

    obj_eval = obj.evaluated_get(depsgraph)
    temp_mesh = obj_eval.to_mesh(preserve_all_data_layers=True, depsgraph=depsgraph)
    if temp_mesh is None:
        continue

    bm = bmesh.new()
    bm.from_mesh(temp_mesh)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(temp_mesh)
    bm.free()

    temp_mesh.calc_loop_triangles()

    uv_data = temp_mesh.uv_layers.active.data if temp_mesh.uv_layers.active else None
    world = inst.matrix_world
    
    material = obj.data.materials[0]
    texture_path = get_material_texture_path(material)

    print(obj.name, texture_path)
    
    mesh_blob = bytearray()

    vertices_blob = bytearray()
    vertex_count = 0

    for tri in temp_mesh.loop_triangles:
        for loop_idx in tri.loops:
            loop = temp_mesh.loops[loop_idx]
            v = temp_mesh.vertices[loop.vertex_index]
            wp = world @ v.co

            if uv_data:
                uv = uv_data[loop_idx].uv
                u, vv = uv.x, uv.y
            else:
                u, vv = 0.0, 0.0

            vertices_blob += struct.pack(
                "5f",
                wp.x, wp.z - 1, -wp.y,
                u, vv
            )
            vertex_count += 1


    mesh_blob += struct.pack("<I", len(texture_path))
    texture_path_bytes = texture_path.encode("utf-8")
    mesh_blob += texture_path_bytes
    mesh_blob += struct.pack("<I", vertex_count)
    mesh_blob += vertices_blob

    # Add this mesh to the complete level data.
    level_blob += mesh_blob
    mesh_count += 1

    obj_eval.to_mesh_clear()


# --- WRITE FILE ---
with open(file_path, "wb") as f:
    f.write(struct.pack("I", mesh_count))
    f.write(level_blob)


print(f"Exported {mesh_count} meshes")