Input_State :: struct {
    is_pressed : [256] bool;
    just_pressed : [256] bool;
    just_released : [256] bool;

    mouse_just_pressed : bool;
    mouse_just_released: bool;
    mouse_pressed : bool;

    rmouse_just_pressed : bool;
    rmouse_just_released: bool;
    rmouse_pressed : bool;

    mouse_motion_x : s32;
    mouse_motion_y : s32;
    mouse_wheel : s32;

    mwheel_just_pressed : bool;
    mwheel_just_released: bool;
    mwheel_pressed : bool;

    just_closed_window : bool;

    sdl_joystick: *SDL_Joystick;
    joystick: Joystick_State;
}

Joystick_State :: struct {
    deadzone := 2000;
    left_stick: Vector2;
    right_stick: Vector2;

    left_trigger: float;
    right_trigger: float;

    is_pressed: [32] bool;
    just_pressed: [32] bool;
    just_released: [32] bool;
}


poll_input :: (using input: *Input_State) {
    memset(*input.just_pressed, 0, size_of(bool) * 256);
    memset(*input.just_released, 0, size_of(bool) * 256);
    memset(*input.joystick.just_released, 0, size_of(bool) * 32);
    memset(*input.joystick.just_pressed, 0, size_of(bool) * 32);
    input.mouse_just_pressed = false;
    input.mouse_just_released = false;
    input.rmouse_just_pressed = false;
    input.rmouse_just_released = false;
    input.mwheel_just_pressed = false;
    input.mwheel_just_released = false;

    input.just_closed_window = false;
    
    input.mouse_wheel = 0;
    input.mouse_motion_x = 0;
    input.mouse_motion_y = 0;

    if SDL_NumJoysticks() > 0 && sdl_joystick == null {
        sdl_joystick = SDL_JoystickOpen(0);
        if sdl_joystick == null {
            print("Failed to open joystick!\n");
        }
    }

    e : SDL_Event;
    while SDL_PollEvent(*e) {
        ImGui_ImplSdl_ProcessEvent(*e);
        io := ImGui.GetIO();
        
        if e.type == SDL_KEYDOWN && e.key.repeat == 0 {
            input.just_pressed[e.key.keysym.scancode] = true;
            input.is_pressed[e.key.keysym.scancode] = true;
        } else if e.type == SDL_KEYUP {
            input.just_released[e.key.keysym.scancode] = true;
            input.is_pressed[e.key.keysym.scancode] = false;
        }

        if e.type == SDL_QUIT {
            input.just_closed_window = true;
            print("huh\n");
            return;
        }

        if (io.WantCaptureMouse) {
            continue;
        }

        if e.type == SDL_MOUSEBUTTONDOWN && e.button.button == SDL_BUTTON_LEFT {
            input.mouse_pressed = true;
            input.mouse_just_pressed = true;
        } else if e.type == SDL_MOUSEBUTTONUP && e.button.button == SDL_BUTTON_LEFT {
            input.mouse_pressed = false;
            input.mouse_just_released = true;
        } else if e.type == SDL_MOUSEMOTION {
            input.mouse_motion_x = e.motion.xrel;
            input.mouse_motion_y = e.motion.yrel;
        }

        if e.type == SDL_MOUSEBUTTONDOWN && e.button.button == SDL_BUTTON_RIGHT {
            input.rmouse_pressed = true;
            input.rmouse_just_pressed = true;
        } else if e.type == SDL_MOUSEBUTTONUP && e.button.button == SDL_BUTTON_RIGHT {
            input.rmouse_pressed = false;
            input.rmouse_just_released = true;
        }

        if e.type == SDL_MOUSEBUTTONDOWN && e.button.button == SDL_BUTTON_MIDDLE {
            input.mwheel_pressed = true;
            input.mwheel_just_pressed = true;
        } else if e.type == SDL_MOUSEBUTTONUP && e.button.button == SDL_BUTTON_MIDDLE {
            input.mwheel_pressed = false;
            input.mwheel_just_released = true;
        }

        if e.type == SDL_MOUSEWHEEL {
            input.mouse_wheel = e.wheel.y;
        }

        // Joystick
        if e.type == SDL_JOYAXISMOTION {
            // Check for triggers first
            if e.jaxis.axis == 4 || e.jaxis.axis == 5 {
                trigger: *float;
                if e.jaxis.axis == 4 {
                    trigger = *input.joystick.left_trigger;
                } else {
                    trigger = *input.joystick.right_trigger;
                }
                // if e.jaxis.axis % 2 == 1 {
                normalized_value := ((e.jaxis.value / 32767.0) + 1.0) / 2.0;
                trigger.* = normalized_value;
            } else {
                stick: *Vector2;
                if e.jaxis.axis == 0 || e.jaxis.axis == 1 {
                    stick = *joystick.left_stick;
                } else if e.jaxis.axis == 2 || e.jaxis.axis == 3 {
                    stick = *joystick.right_stick;
                }

                // X axis motion
                if e.jaxis.axis % 2 == 0 {
                    normalized_value := e.jaxis.value / 32767.0;
                    if e.jaxis.value < -joystick.deadzone {
                        stick.x = normalized_value;
                    } else if e.jaxis.value > joystick.deadzone {
                        stick.x = normalized_value;
                    } else {
                        stick.x = 0;
                    }
                }
                // Y axis motion
                if e.jaxis.axis % 2 == 1 {
                    normalized_value := e.jaxis.value / 32767.0;
                    if e.jaxis.value < -joystick.deadzone {
                        stick.y = normalized_value;
                    } else if e.jaxis.value > joystick.deadzone {
                        stick.y = normalized_value;
                    } else {
                        stick.y = 0;
                    }
                }

            }
        } else if e.type == SDL_JOYBUTTONDOWN {
            input.joystick.is_pressed[e.jbutton.button] = true;
            input.joystick.just_pressed[e.jbutton.button] = true;
        } else if e.type == SDL_JOYBUTTONUP {
            input.joystick.is_pressed[e.jbutton.button] = false;
            input.joystick.just_released[e.jbutton.button] = true;
        }
    }
}

get_mouse_position_explicit :: () -> s32, s32 {
    mouse_x, mouse_y : s32;
    SDL_GetMouseState(*mouse_x, *mouse_y);
    return mouse_x, mouse_y;
}

get_mouse_position :: () -> Vector2 {
    mouse_x, mouse_y : s32;
    SDL_GetMouseState(*mouse_x, *mouse_y);
    res := Vector2.{xx mouse_x, xx mouse_y};
    return res;
}
