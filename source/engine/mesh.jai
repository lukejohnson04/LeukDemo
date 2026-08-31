
Vertex :: struct {
    pos: Vector3;
    uv: Vector2;
}

Mesh :: struct {
    vao: GLuint;
    vbo: GLuint;
    vertices: [..] Vertex;
    texture: Texture_Handle;
}

mesh_init :: (mesh: *Mesh) {
    glGenBuffers(1, *mesh.vbo);
    glGenVertexArrays(1, *mesh.vao);
}

mesh_valid :: (mesh: Mesh) -> bool {
    return mesh.vao != 0 && mesh.vbo != 0;
}

put_vertex :: (mesh: *Mesh, vert: Vertex) {
    if mesh_valid(mesh) == false {
        print("Error: put_vertex called but mesh is not valid!\n");
        assert(false);
        return;
    }
    array_add(*mesh.vertices, vert);
}

mesh_generate :: (mesh: *Mesh) {
    glBindBuffer(GL_ARRAY_BUFFER, mesh.vbo);
    glBufferData(GL_ARRAY_BUFFER, size_of(type_of(mesh.vertices.data[0])) * mesh.vertices.count, mesh.vertices.data, GL_STATIC_DRAW);
    
    param_size : u32 = size_of(Vertex);

    attr : u32 = 0;

    glBindVertexArray(mesh.vao);
    // position attribute
    glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, param_size, null);
    glEnableVertexAttribArray(0);
    attr += 1;
    // uv attribute
    glVertexAttribPointer(attr, 2, GL_FLOAT, GL_FALSE, param_size, cast(*void)(size_of(float32) * 3));
    glEnableVertexAttribArray(attr);
    attr += 1;

    glBindVertexArray(0);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
}

mesh_draw :: (mesh: *Mesh) {
    if mesh_valid(mesh.*) == false {
        print("Error: call mesh_init before mesh_draw!\n");
        return;
    }

    glBindVertexArray(mesh.vao);
    glBindBuffer(GL_ARRAY_BUFFER, mesh.vbo);
    glDrawArrays(GL_TRIANGLES, 0, xx mesh.vertices.count);
}