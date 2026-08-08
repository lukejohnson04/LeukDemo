
Vertex_Component :: enum_flags {
    X :: 1;
    Y :: 2;
    Z :: 4;
    XYZ :: X | Y | Z;
    
    LIGHT :: 8;
    UV_DISABLED :: 16;
    PATHFINDING :: 32;   
}

Vertex :: struct($T: Vertex_Component = .XYZ) {
    #if T & .X {
        x: float32;
    }
    #if T & .Y {
        y: float32;
    }
    #if T & .Z {
        z: float32;
    }

    #if T & .XYZ {
        #overlay (x) #as pos: Vector3;
    }

    #if T & .UV_DISABLED == 0 {
        u, v: float32;
    }

    #if T & .LIGHT {
        light: float32;
    }

    #if T & .PATHFINDING {
        solid: bool;
    }
}

Mesh :: struct($T: Vertex_Component = .XYZ, $MAX_VERTICES := 256) {
    vao: GLuint;
    vbo: GLuint;
    
    vertices: Array(Vertex(T), MAX_VERTICES);

    texture_address: [128] u8;
    texture_address_length: s32;
    texture: Resource(Texture);
}

mesh_valid :: (mesh: Mesh) -> bool {
    return mesh.vao != 0 && mesh.vbo != 0;
}

mesh_free :: (mesh: *Mesh) {
    if mesh.vertices.count > 0 {
        mesh.vertices.count = 0;
    }
}

mesh_init :: (mesh: *Mesh) {
    glGenBuffers(1, *mesh.vbo);
    glGenVertexArrays(1, *mesh.vao);
}

mesh_push_vertex :: (mesh: *Mesh($T, $MAX_VERTICES), vert: Vertex(T)) {
    add_to_array(*mesh.vertices, vert);
}

mesh_generate :: (mesh: *Mesh($T, $MAX_VERTICES)) {
    glBindBuffer(GL_ARRAY_BUFFER, mesh.vbo);
    glBufferData(GL_ARRAY_BUFFER, size_of(type_of(mesh.vertices.data[0])) * mesh.vertices.count, mesh.vertices.data.data, GL_STATIC_DRAW);
    
    param_size : u32 = size_of(Vertex(T));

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

    // light attribute
    #if mesh.T & .LIGHT {
        glVertexAttribPointer(attr, 1, GL_FLOAT, GL_FALSE, param_size, cast(*void)(size_of(float32) * 5));
        glEnableVertexAttribArray(attr);
        attr += 1;
    }
    glBindVertexArray(0);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
}



mesh_draw :: (mesh: *Mesh, draw_type := GL_TRIANGLES) {
    if mesh_valid(mesh.*) == false {
        print("Error: call mesh_init before mesh_draw!\n");
        return;
    }

    glBindVertexArray(mesh.vao);
    glBindBuffer(GL_ARRAY_BUFFER, mesh.vbo);
    glDrawArrays(xx draw_type, 0, xx mesh.vertices.count);
}

