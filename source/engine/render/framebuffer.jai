
Framebuffer :: struct {
    tex: Texture;
    id: GLuint;
    w, h: int;
}


set_framebuffer :: (buffer: *Framebuffer = null) {
    glBindFramebuffer(GL_FRAMEBUFFER, ifx buffer == null 0 else buffer.id);
    if buffer == null {
        glViewport(0, 0, WINDOW_WIDTH, WINDOW_HEIGHT);
    } else {
        glViewport(0, 0, xx buffer.w, xx buffer.h);
    }
}

clear_framebuffer :: (r: float, g: float, b: float, a: float) {
    glClearColor(r, g, b, a);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
}

create_framebuffer :: (width: s32, height: s32) -> Framebuffer {
    buffer: Framebuffer;

    prepare_framebuffer_texture :: (texture: *Texture, width: s32, height: s32) {
        glGenTextures(1, *texture.id);
        glBindTexture(GL_TEXTURE_2D, texture.id);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, xx width, xx height, 0, GL_RGBA, GL_UNSIGNED_BYTE, null);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        glGenerateMipmap(GL_TEXTURE_2D);
        glBindTexture(GL_TEXTURE_2D, 0);

        texture.width = width;
        texture.height = height;
    }

    prepare_framebuffer_texture(*buffer.tex, width, height);

    glGenFramebuffers(1, *buffer.id);
    glBindFramebuffer(GL_FRAMEBUFFER, buffer.id);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, buffer.tex.id, 0);

    // Depth buffer
    depthRBO: GLuint;
    glGenRenderbuffers(1, *depthRBO);
    glBindRenderbuffer(GL_RENDERBUFFER, depthRBO);
    glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH_COMPONENT24, xx width, xx height);
    glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER, depthRBO);

    glBindFramebuffer(GL_FRAMEBUFFER,0);


    buffer.w = width;
    buffer.h = height;

    return buffer;
}
