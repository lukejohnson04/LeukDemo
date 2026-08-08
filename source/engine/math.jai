Rect :: struct {
    x: float32;
    y: float32;
    w: float32;
    h: float32;

    #overlay (x) #as pos: Vector2;
    #overlay (w) #as size: Vector2;
    #overlay (x) #as p1: Vector2;
    #overlay (w) #as p2: Vector2;
}

rect_contains_point :: (rect: Rect, pos: Vector2) -> bool {
    return rect_contains_point(rect, pos.x, pos.y);
}

rect_contains_point :: (using rect: Rect, px: float, py: float) -> bool {
    if (!w || !h) {
        return false;
    }
    return (px >= x && px <= x + w && py >= y && py <= y + h);
}

do_rects_overlap :: (a: Rect, b: Rect) -> bool {
    if (a.x > b.x && a.x < b.x + b.w) || (a.x + a.w > b.x && a.x + a.w < b.x + b.w) {
        if (a.y > b.y && a.y < b.y + b.h) || (a.y + a.h > b.y && a.y + a.h < b.y + b.h) {
            return true;
        }
    }
    return false;
}

degrees :: (radians: float32) -> float32 {
    return radians * (180.0 / PI);
}

radians :: (degrees: float32) -> float32 {
    return degrees * (PI / 180.0);
}

angle_to_point :: (a: Vector2, b: Vector2) -> float {
    return atan2(a.y - b.y, a.x - b.x);
}

vector_to_radians :: (a: Vector2) -> float {
    return atan2(a.y, a.x);
}

radians_to_vector :: (rad: float32) -> Vector2 {
    return .{cos(rad), sin(rad)};
}

normalize_angle :: (a: float32) -> float32 {
    angle := a;
    while angle > PI * 2 {
        angle -= PI * 2;
    }
    while angle < 0 {
        angle += PI * 2;
    }
    return angle;
}


distance_between :: (a: Vector2, b: Vector2) -> float {
    return sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2));
}

distance_between :: (a: Vector3, b: Vector3) -> float {
    return sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2) + pow(b.z - a.z, 2));
}


#import "Math";