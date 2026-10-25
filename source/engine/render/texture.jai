
Texture :: struct {
    id: GLuint;
    width, height: s32;
    channels: s32;
}


Texture_Handle :: struct {
    id: s32;
}

operator == :: (a: Texture_Handle, b: Texture_Handle) -> bool {
    return a.id == b.id;
}

Texture_Handle_Null :: Texture_Handle.{ -1 };

load_texture :: (path: string, log_errors := false) -> Texture, bool {
    tex: Texture;

    data := stbi_load(path.data, *tex.width, *tex.height, *tex.channels, 0);
    if data == null {
        print("At path \"%\" Error: %\n", path, to_string(stbi_failure_reason()));
        return tex, false;
    }
    tex = load_texture_from_bitmap(data, tex.width, tex.height);
    return tex, true;
}

load_texture_from_bitmap :: (data: *void, width: s32, height: s32) -> Texture {
    tex: Texture;
    tex.width = width;
    tex.height = height;

    glGenTextures(1, *tex.id);
    glBindTexture(GL_TEXTURE_2D, tex.id);
    
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, xx tex.width, xx tex.height, 0, GL_RGBA, GL_UNSIGNED_BYTE, data);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    // glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    // glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glGenerateMipmap(GL_TEXTURE_2D);
    return tex;
}
