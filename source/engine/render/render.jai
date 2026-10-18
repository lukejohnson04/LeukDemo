

draw_texture :: (_texture: Texture_Handle, source: Rect, dest: Rect) {
    texture := get_texture_from_handle(_texture);
    bind_texture(_texture);
    
    texture_size := Vector2.{xx texture.width, xx texture.height};

    u1, u2, v1, v2 : float32;
    u1 = source.x / texture_size.x;
    u2 = (source.x + source.w) / texture_size.x;
    v1 = source.y / texture_size.y;
    v2 = (source.y + source.h) / texture_size.y;

    vertices := float32.[
        dest.x, dest.y, 0,  u1, v1,
        dest.x + dest.w, dest.y, 0,  u2, v1,
        dest.x + dest.w, dest.y + dest.h, 0,  u2, v2,
        dest.x, dest.y + dest.h, 0,  u1, v2
    ];

    glBindVertexArray(context.runtime.intermediate_vao);
    glBindBuffer(GL_ARRAY_BUFFER, context.runtime.intermediate_vbo);
    glBufferData(GL_ARRAY_BUFFER, size_of(float32) * 20, *vertices, GL_STATIC_DRAW);

    glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 5 * size_of(float32), null);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 5 * size_of(float32), xx (3 * size_of(float32)));
    glEnableVertexAttribArray(1);
    glBindBuffer(GL_ARRAY_BUFFER, 0);

    glDrawArrays(GL_TRIANGLE_FAN, 0, 4);
    glBindVertexArray(0);
}

draw_fill_rect :: (dest: Rect) {
    using dest;
    vertices := float32.[
        x,      y,      0,
        x + w,  y,      0,
        x + w,  y + h,  0,
        x,      y + h,  0
    ];

    glBindVertexArray(context.runtime.intermediate_vao);
    glBindBuffer(GL_ARRAY_BUFFER, context.runtime.intermediate_vbo);
    glBufferData(GL_ARRAY_BUFFER, size_of(float32) * vertices.count, vertices.data, GL_STATIC_DRAW);

    // position
    glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 3 * size_of(float32), null);
    glEnableVertexAttribArray(0);

    glDrawArrays(GL_TRIANGLE_FAN, 0, 4);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindVertexArray(0);
}



#load "framebuffer.jai";
#load "texture.jai";
#load "shader.jai";
