# Render mascot, animation, AR tracking & pipeline asset

Các kỹ thuật từ mascot 3D (`components/Mascot.tsx`, ~2800 dòng), các thử nghiệm AR, và
các script chuẩn bị asset trong Blender. Phần lớn là bản port/mở rộng của iOS `MascotScene` /
`MascotModel`. Đều là thử nghiệm, nhưng các kỹ thuật thì tái dùng được.

## A. Render & animation từng frame (`components/Mascot.tsx`)

**Áp blendshape** — một lookup `BLEND_MAP` (src: Mascot.tsx:41) ánh xạ tên shape ARKit
sang 13 trọng số viseme; duyệt `morphTargetDictionary` / `morphTargetInfluences` của mọi mesh
mỗi frame. Các key shape thiếu bị bỏ qua âm thầm, nên rig phủ một phần vẫn chạy được.
Khi AR cung cấp blendshape live, **mọi shape không được map đều bị zero** để chặn rò rỉ viseme
cũ (src: Mascot.tsx:2274).

**Rig chiếu sáng ba điểm** (src: Mascot.tsx:2801) — KEY ấm trước-trái `(1.0,0.92,0.82)`,
FILL lạnh đối diện `(0.78,0.88,1.0)`, RIM nhuốm màu theo lesson đặt phía sau/trên để bật silhouette,
trên nền môi trường studio HDRI (để vật liệu PBR metalness/roughness không bị đọc thành phẳng-tối).
Spec tạo backdrop được tinh chỉnh để khớp rig này (sáng từ trên-trước ấm, không chiếu từ dưới lên).

**Pass da/môi-hồng procedural** (src: Mascot.tsx:67) — cho model chỉ-có-đầu không có texture baked,
vẽ một texture canvas 1024²: nền đào + gradient môi-hồng tỏa tròn ở UV-y≈0.37 +
shading hốc mắt; răng nhuốm gần-trắng qua một material riêng. Phản chiếu iOS
`applySkinTextureSubstitute`. **Bỏ qua với GLB full-body** (`isHead:false`) để không xóa
vật liệu PBR baked.

**Sự sống idle** để mascot không bao giờ đứng yên:
- Breathing cột sống — nghiêng ±0.015 rad + scale ngực ±1.2% ở ~0.25 Hz (src: Mascot.tsx:1112).
- Chuyển trọng tâm khung chậu ±0.6° ở ~0.15 Hz; đầu micro-sway yaw ±2°/pitch ±1° (src: Mascot.tsx:1692).
- **Saccade mắt** — target nhìn ngẫu nhiên mới mỗi 1–3 s, low-pass smooth, map sang ARKit
  morph `eyeLook*` (src: Mascot.tsx:2246). Tắt khi AR Mirror nắm quyền điều khiển mắt.
- **Chuỗi nụ cười** — vòng lặp nụ cười tiến hóa 10 s, 7 keyframe với easing smoothstep, cộng
  "smile pulse" ngẫu nhiên mỗi 10–20 s (src: Mascot.tsx:2631) — tránh nụ cười đông cứng.

**Hệ cử chỉ / pose:**
- **Hàng đợi cử chỉ one-shot** — parent đặt `pendingGestureRef.current = 'hello'|'bye'|'laugh'`;
  mascot nhặt nó ở frame kế và xóa đi (chỉ khi idle). Tự bắn `hello`
  một lần mỗi lần load trang, `bye` khi clear-chat (src: page.tsx:165, 456).
- **Hand pose** — 9 preset ngón tay (fist/point/thumbsUp/peace/ok/one/two/three/heart) dưới dạng
  giá trị cuộn 3 đoạn cho mỗi ngón; ease in/out + crossover pose-to-pose (src: Mascot.tsx:186,
  2143). `count123` nâng tay và đếm "one/two/three" với hand pose + speech đồng bộ.
- **Cử chỉ tay qua delta world-space** — `bone.quaternion = parentWorldInv·(worldDelta·restWorld)`
  (src: Mascot.tsx:2035). Delta world đối xứng L/R dù local frame của mỗi xương đòn
  khác nhau; đây là frame duy nhất ổn định cho arm pose đối xứng.

**Beat gesture đồng bộ với từ TTS** (src: Mascot.tsx:1716) — đọc cùng schedule
`WordScheduleEntry[]` + `audio.currentTime`, bắn một cú vẩy cẳng tay nhỏ ở **mỗi từ thứ 3**,
luân phiên L/R, với envelope sin 0.22 s. Tái dùng schedule lip-sync để nhấn nhá cơ thể —
rẻ, hiệu quả.

**Thứ tự update quan trọng** (src: Mascot.tsx ~2511) — ghi procedural trước (idle, lean,
legs, posture, head, cử chỉ tay), rồi **`mixer.update()` cuối** (clip Mixamo chỉ override
các xương trong whitelist của nó), rồi **cuộn ngón tay cuối cùng** để cuộn luôn thắng. Đối tượng
`AnimationMixer` được dựng **lười ở lần đầu vào demo-mode**, không bao giờ ở mount, để tránh
đăng ký trước các property binding tranh chấp với ghi xương procedural (src: Mascot.tsx:1265).

## B. AR Mirror — face → blendshapes (`components/ARMirror.tsx`, thử nghiệm)

Webcam → MediaPipe **FaceLandmarker** (GPU, `runningMode:VIDEO`, `outputFaceBlendshapes` +
`outputFacialTransformationMatrixes`). MediaPipe phát ra tên blendshape **chuẩn ARKit**, nên
việc map sang mascot là **trực tiếp theo tên** (bỏ `_neutral`); ghi thẳng vào
`arBlendshapesRef` (src: ARMirror.tsx:129). Head pose: phân rã ma trận transform 4×4 thành
Euler `YXZ`, với **lật dấu theo từng trục được xác định bằng thực nghiệm** (đảo dấu yaw/pitch/roll cho
cảm giác soi gương, verified 2026-05-11) và clamp biên độ. Gotcha: guard tránh xử lý lại theo
`video.currentTime` để bỏ frame trùng; khi mất mặt thì đặt neutral `{}` để mascot quay
về idle.

## C. AR Body — pose → bones (`components/ARBody.tsx`, thử nghiệm)

Webcam → MediaPipe **PoseLandmarker** (lite, 33 landmark, `worldLandmarks`). Dùng
**retargeting tương đối theo calibration**: người dùng chạm "Calibrate" ở pose trung tính, rồi mỗi frame
áp `(currentDirection − calibratedDirection)` như một delta rotation cho mỗi xương — né hẳn
việc chuyển đổi hệ tọa độ tuyệt đối. `aimBone` tính hướng world của một đoạn
từ hai khớp (shoulder→elbow, elbow→wrist, ears→nose), chuyển delta sang parent-local
(`parentWorld⁻¹·delta·parentWorld`), rồi slerp vào (src: ARBody.tsx:506). X bị đảo dấu cho
cảm giác soi gương đúng nghĩa (đổi từ cảm giác "bạn nhảy đối diện" vào 2026-05-11).

## D. Pipeline chuẩn bị asset (Blender + Python, `scripts/*.py`)

Cách các GLB trong `public/` được tạo ra. Pipeline: **animation Mixamo FBX → Rokoko retarget lên
rig mascot → bake thành NLA track → auto-weight skin → export GLB với ARKit blendshapes +
Draco**, cộng thêm một bản **export USDZ riêng cho iOS**.

- `bake_mixamo_anims.py` (arkit8 / head) & `bake_mixamo_anims_arkit12.py` (arkit12 / full-body +
  ngón tay): import từng Mixamo FBX, đặt armature source/target của Rokoko, `build_bone_list()` +
  `retarget_animation()`, đổi tên action kết quả với `use_fake_user`, push vào một NLA track cho mỗi
  clip (Walking/Waving/turns/…).
- **Thời điểm bind rest-pose** (gotcha then chốt): đặt armature `pose_position = 'REST'` *sau* khi
  bake hết NLA nhưng *trước* auto-weight, để skin bind vào T-pose thật (không phải frame 1 của
  clip Walking); lật về `'POSE'` trước export để các NLA strip thật sự được evaluate.
- **Shim Blender 5.x** — một proxy khôi phục API `Action.fcurves` đã bị bỏ (và đổi tên kwarg
  `action_group`→`group_name`) để addon Rokoko cũ vẫn chạy (src:
  bake_mixamo_anims.py:39).
- Export: `export_animation_mode="NLA_TRACKS"` (mỗi clip một glTF animation riêng),
  `export_morph=True` (ARKit blendshapes), Draco level 6. Three.js GLTFLoader tự phát hiện Draco.
- `export_mascot_usdz.py` — biến thể iOS: giải nén texture đã pack ra /tmp (USD exporter không đọc được
  ảnh đã pack), gắn mắt/răng/lưỡi qua **skinning** chứ không bone-parenting (USD exporter của Blender
  tạo skeleton riêng cho mesh bone-parented, làm hỏng iOS), và
  `export_animation=False` (iOS drive rig theo kiểu procedural).
- `rebind_and_export*.py` — re-skin một body model không phải Mixamo; `inspect_*.py` — chẩn đoán
  (shape key, ngón tay, chân, extents).

## E. Specs cho designer (đã commit vào repo)

- **`backdrop-spec.md`** — cách tạo/sinh PNG backdrop theo từng scenario (1080×1920, 78% trên là
  cảnh, 22% dưới bị mask đi, phong cách 3D-cartoon, ánh sáng từ trên-trước ấm để khớp rig, không có
  người/chữ/khuôn mặt, cột giữa để trống cho silhouette mascot). Bao gồm một template prompt
  Midjourney/SDXL dùng ngay được và một brief màu theo từng scenario gắn với `lesson.backdropGradient`.
  **Tái dùng được cho background scenario production.**
- **`hand-gesture.md`** — spec rig ngón tay mascot V12: 15 xương/bàn tay (5 chuỗi × 3), tên xương
  chính xác (`L_HandIndex1..3` v.v.), đặt tại khớp giải phẫu, **local +X = trục cuộn**,
  weighting qua automatic weights, ≥2 edge loop mỗi đoạn ngón, cài đặt export glTF. Đây là
  rig mà code hand-pose trong `Mascot.tsx` phụ thuộc vào.
