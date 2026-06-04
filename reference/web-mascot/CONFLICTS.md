# CONFLICTS — web-mascot vs. SoT production

Chỗ prototype này **bất đồng** với source of truth production
(`contracts/api/openapi.yaml`, `contracts/design/tokens.json`, các feature spec đã thu thập).
Định dạng: **Reference nói X / Production nói Y → PM quyết.** Đây *không* phải bug cần sửa trong
prototype — nó là một artifact nghiên cứu. Chúng được gắn cờ để không ai copy một giá trị prototype
vào contract do nhầm lẫn, và để PM quyết định cái gì (nếu có) nên được promote.

---

## 1. Host backend & shape API — cái lớn nhất

- **Reference nói:** backend tutor live là **Apero-LLM tại
  `http://45.78.203.38:8003/v1/chat/completions`** — một API **OpenAI chat-completions stateless**,
  HTTP thuần; client gửi lại full `messages[]` mỗi lượt. Một backend thứ hai
  không dùng (`/api/tutor/threads/*`) nói theo shape **OpenAI Assistants** (threads /
  messages / runs).
- **Production nói:** một host chính
  **`https://api-chatbot-ai-iip505.dev.aperogroup.ai/api/v1`**, truy cập qua
  SDK `AperoServiceKitSwift`. Mô hình hội thoại là `POST /conversations` →
  `POST /learning/session/{conversationId}` **SSE** (event `stream_chunk`, `lesson_turn`,
  `tts_ready`, `stream_end`, …), gắn với lessons/missions/CEFR/scoring.
  **`contracts/api/openapi.yaml` ghi rõ host `45.78.203.38` "KHÔNG tồn tại trong
  codebase này — chỉ có một host chính"** (comment header, dòng 10-11).
- **→ PM quyết:** Prototype dựng trên một host mà contract production gọi là legacy /
  không tồn tại, và trên một giao thức hội thoại hoàn toàn khác. Không có gì trong phần đấu nối API của
  repo này nên ảnh hưởng tới `contracts/api/`. (Ngoại lệ *duy nhất* đáng xem là lip-sync
  schedule — xem #8 / Promote.)

## 2. Mô hình Auth

- **Reference nói:** static bearer token (`APERO_API_KEY`, default `token-abc123`) cho
  Apero-LLM; một `TUTOR_API_TOKEN` riêng + header `app-name`/`x-api-bundleid` cho tutor
  API. Không login, không refresh.
- **Production nói:** login ẩn danh **deviceId → JWT (access+refresh)**, auto-refresh khi
  ERR108 rồi re-login khi thất bại, token trong Keychain, cộng một **bộ ba chữ ký** RSA do SDK quản lý
  (`x-api-signature`/`x-api-timestamp`/`x-api-bundleid`). (openapi §Global conventions.)
- **→ PM quyết:** Auth hoàn toàn khác. Auth của prototype là loại dùng-một-lần-rồi-bỏ.

## 3. Phân phối TTS

- **Reference nói:** một lời gọi **Inhouse TTS** riêng
  (`…/ai-wrapper-service…/api/v5/tts`, `{input, refAudio}` → `data.url` MP3), thực hiện *sau*
  reply LLM, với một giọng tham chiếu cố định `uploads/grateful_soft_father.mp3`.
- **Production nói:** TTS đến **bên trong stream SSE của session** dưới dạng một event `tts_ready`
  mang theo một `audioUrl` (phục vụ từ CDN `static.apero.vn`). Không có lời gọi TTS riêng từ client,
  không lộ ra núm `refAudio`.
- **→ PM quyết:** Cơ chế khác và host audio khác. Endpoint TTS độc lập + ref-voice của prototype
  không phải đường dẫn production.

## 4. STT / thu mic

- **Reference nói:** **Web Speech API** của trình duyệt (chỉ Chrome/Safari; Firefox hiện fallback),
  500 ms đuôi khi thả, chỉ-transcript (không upload audio).
- **Production nói:** STT iOS on-device **cộng** upload audio mỗi lượt lên S3 qua
  `GET /upload/presigned-url` (best-effort, exponential backoff, fallback chỉ-text); luật mic
  phong phú hơn (<1s bỏ qua, 30s tự thả, barge-in). (`features/ai-speaking/spec.md`.)
- **→ PM quyết:** STT của nền web là một ràng buộc khi port, không phải quyết định sản phẩm.
  Prototype hoàn toàn không có upload audio.

## 5. Persona & đối tượng — "trẻ em" vs roleplay người lớn

- **Reference nói:** system prompt = *"You are Reed, a friendly English tutor **for kids**.
  Reply in 1-2 short, simple sentences."* (`api/chat/route.ts:22`).
- **Production nói:** các scenario **roleplay người lớn** phân theo cấp CEFR — chính
  `knowledgeTree.ts` của prototype liệt kê *HR phone screen, đàm phán lương, trình bày roadmap quý,
  đánh giá hiệu suất*. Đó không phải "cho trẻ em," và talk-timer/mission/scoring của production
  được xây quanh chúng.
- **→ PM quyết:** Persona "Reed / for kids" mâu thuẫn với catalog scenario chuyên nghiệp người lớn
  (kể cả cái trong chính repo này). Đừng coi prompt này là chuẩn mực.

## 6. Ngôn ngữ thiết kế / tokens

- **Reference nói:** một **cảnh 3D tối, đắm chìm, toàn màn hình** — gradient tỏa tròn (xanh-vừa
  → navy `rgb(8,18,50)`), PNG backdrop theo từng lesson, chiếu sáng ba điểm; UI chrome dùng **màu
  mặc định Tailwind** (`blue-500`, `red-500`) và không có font tùy chỉnh.
- **Production nói:** `contracts/design/tokens.json` **chỉ light-mode** (`background
  #FFFFFF`), brand = **dải indigo** (`primary500 #6366F1`), font = **Bricolage Grotesque**.
  (Trùng một phần: `color.component.quiz` của production *có* dùng một stack navy tối —
  `backgroundTop #061226` — là chỗ duy nhất mà look tối-đắm-chìm được cho phép.)
- **→ PM quyết:** Look tối đắm chìm của mascot là thế giới hình ảnh riêng của nó; nó bỏ qua
  hệ token production. Nếu một màn mascot/quiz được ship, chỉ palette `quiz` tối là
  được contract bảo chứng — phần còn lại của màu prototype là tùy tiện.

## 7. Catalog scenario — ID & nguồn

- **Reference nói:** scenario là một **cây TS hardcode** (`lib/knowledgeTree.ts`) với ID
  local (`context.001`/`topic.001`/`scenario.001`), tùy chọn dựng lại từ một **Google Sheet**
  (ID thành `sheet.sc.<slug>`), ảnh upload lên **Strapi** và ghi ngược vào sheet.
- **Production nói:** dữ liệu explore/scenario đến từ backend —
  `GET /explore/contexts`, `/explore/contexts/{id}/topics`, scenario với ID từ server, progress,
  `availableLessons[]` theo CEFR. Không có cây hardcode phía client, không phụ thuộc runtime vào
  sheet/Strapi.
- **→ PM quyết:** Luồng Sheet→cây→CMS là một công cụ **soạn nội dung**, không phải nguồn
  dữ liệu runtime. Chủ đích cấu trúc ("26 scenario × 6 CEFR = 156 lesson") khớp với mô hình CEFR
  của production, nhưng ID và cách phân phối thì không. Tốt như công cụ content-ops; không phải contract runtime.

## 8. Nguồn timing lip-sync

- **Reference nói:** lip-sync được drive bởi một schedule word/viseme **tổng hợp, tính ở client**
  (CMU dict + ARPABET coarticulation), với từ dàn **đều** trên audio
  và miệng duyệt theo `audio.currentTime`. Không có timing từ server.
- **Production nói:** `features/ai-speaking/spec.md` đặt lipsync trong hạ tầng dùng chung `Core/MascotModel`
  và ghi audio TTS đến qua SSE `tts_ready`; **nguồn timing viseme không được đặc tả**
  trong các contract.
- **→ PM quyết:** Không phải xung đột cứng — đúng hơn là một **khoảng trống chưa được lấp ở production**. Đây là
  ứng viên *promote* mạnh nhất (xem dưới): một lip-sync deterministic, không cần timing server,
  hoạt động được mà bất kỳ TTS nào trả về một URL đều dùng được.

---

## Con trỏ nhanh "promote?" (chi tiết trong các ghi chú khác)

- **Đáng promote:** pipeline lip-sync (`mascot-lipsync.md`), pipeline asset Blender→GLB(ARKit
  blendshapes, Draco)→USDZ, spec tạo backdrop + template prompt AI, kỹ thuật
  cử chỉ/beat-sync, và workflow content-ops Sheet→CMS.
- **KHÔNG promote nguyên trạng:** bất kỳ giá trị host/endpoint/auth/TTS/persona/design API nào ở trên — đó
  là khung sườn prototype mâu thuẫn với SoT.
