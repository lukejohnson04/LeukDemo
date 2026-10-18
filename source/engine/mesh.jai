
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

mesh_free :: (mesh: *Mesh) {
    if mesh.vertices.count > 0 {
        mesh.vertices.count = 0;
    }
    if mesh.vao != 0 {
        glDeleteVertexArrays(1, *mesh.vao);
    }
    if mesh.vbo != 0 {
        glDeleteBuffers(1, *mesh.vbo);
    }
}

put_vertex :: (mesh: *Mesh, vert: .. Vertex) {
    if mesh_valid(mesh) == false {
        print("Error: put_vertex called but mesh is not valid!\n");
        assert(false);
        return;
    }
    array_add(*mesh.vertices, .. vert);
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

mesh_generate_billboard :: (mesh: *Mesh, rect: Rect, tex: Texture_Handle, radius: float, height: float, pos: Vector3, center_vertically := false, flip_y := false, flip_x := false, rotation := 0.0) {
    using context.runtime;
    _rect := rect;

    right := camera.right;

    if rotation != 0.0 {
        axis := Vector3.{0.0, 1.0, 0.0};
        theta : float32 = xx (seconds_since_init() * (PI * 2));
        half_angle : float32 = theta * 0.5;
        q := Quaternion.{xyz = axis * sin(half_angle), w = cos(half_angle)};
        rotate(*right, q);
    }

    p1 := pos - right * radius + WORLD_UP * height * (ifx center_vertically then 0.5 else 1.0);
    p2 := pos + right * radius + WORLD_UP * height * (ifx center_vertically then 0.5 else 1.0);
    p3 := pos + right * radius - WORLD_UP * height * (ifx center_vertically then 0.5 else 0.0);
    p4 := pos - right * radius - WORLD_UP * height * (ifx center_vertically then 0.5 else 0.0);

    if flip_y {
        _rect.y += _rect.h;
        _rect.h *= -1;
    }
    if flip_x {
        _rect.x += _rect.w;
        _rect.w *= -1;
    }

    generate_vertices(_rect, get_texture_from_handle(tex), p1, p2, p3, p4, mesh);
}

generate_vertices :: (source_rect: Rect, tex: Texture, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3, mesh: *Mesh) {
    source := source_rect;
    texture_size := Vector2.{xx tex.width, xx tex.height};

    u1, u2, v1, v2 : float32;
    u1 = source.x / texture_size.x;
    u2 = (source.x + source.w) / texture_size.x;
    v1 = source.y / texture_size.y;
    v2 = (source.y + source.h) / texture_size.y;

    put_vertex(mesh,
        .{{p1.x, p1.y, p1.z},  {u1, v1}},
        .{{p2.x, p2.y, p2.z},  {u2, v1}},
        .{{p3.x, p3.y, p3.z},  {u2, v2}},
        .{{p1.x, p1.y, p1.z},  {u1, v1}},
        .{{p3.x, p3.y, p3.z},  {u2, v2}},
        .{{p4.x, p4.y, p4.z},  {u1, v2}}
    );
}
