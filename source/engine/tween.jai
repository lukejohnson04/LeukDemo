
Tween :: struct {
    ptr: *float;
    start: float;
    end: float;
    len: float;

    timer: float;
    interp : (float, float, float) -> float = default_tween_interp;
    callback : ();

    active: bool;
    handle: Tween_Handle;
    next: Tween_Handle = Tween_Handle_Null;
}

Tween_Handle :: struct {
    id: s32;
}

operator == :: (a: Tween_Handle, b: Tween_Handle) -> bool {
    return a.id == b.id;
}

Tween_Handle_Null :: Tween_Handle.{-1};

get_tween_from_handle :: (handle: Tween_Handle, tweens: [] Tween) -> *Tween {
    assert(handle.id < tweens.count);
    return *tweens[handle.id];
}

// Next won't work bc we use a dynamic array
get_last_tween :: (tween: *Tween, tweens: [] Tween) -> *Tween {
    iter := tween;
    while iter.next != Tween_Handle_Null {
        iter = get_tween_from_handle(iter.next, tweens);
    }
    return iter;
}

add_tween :: (tween: Tween_Handle, to_add: Tween_Handle, tweens: [] Tween) {
    last := get_last_tween(get_tween_from_handle(tween, tweens), tweens);
    last.next = to_add;
    get_tween_from_handle(to_add, tweens).active = false;
}

default_tween_interp :: (a: float, b: float, t: float) -> float {
    return a + (b - a) * t;
}

tweens_update :: (tweens: *[..] Tween, delta: float64) {
    ind := 0;
    while ind < tweens.count {
        defer ind += 1;
        tween := *tweens.*[ind];
        if tween.active == false continue;
        tween.timer += xx delta;
        t := tween.timer / tween.len;
        if t > 1.0 {
            tween.ptr.* = tween.interp(tween.start, tween.end, 1.0);
            callback := tween.callback;
            // delete
            tween.ptr = null;
            tween.active = false;
            if callback {
                callback();
            } if tween.next != Tween_Handle_Null {
                next := get_tween_from_handle(tween.next, tweens.*);
                next.active = true;      
            }
        } else if tween.ptr != null {
            tween.ptr.* = tween.interp(tween.start, tween.end, t);
        }
    }
}

create_tween :: (ptr: *float, start_value: float, end_value: float, length: float, _tween_array: *[..] Tween = null) -> *Tween {
    tween_array := _tween_array;
    if tween_array == null {
        tween_array = *context.runtime.tweens;
    }

    tween := array_add(tween_array);
    tween.* = {};
    tween.handle = {id = xx (tween_array.count - 1)};
    tween.active = true;
    tween.ptr = ptr;
    tween.start = start_value;
    tween.end = end_value;
    tween.len = length;
    tween.ptr.* = start_value;
    tween.timer = 0.0;
    tween.callback = null;
    
    return tween;
}
