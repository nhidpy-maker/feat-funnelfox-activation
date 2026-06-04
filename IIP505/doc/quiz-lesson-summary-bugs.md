# Bug Report — Màn Quiz & Lesson Summary (Feature: AI Speaking)

> Nguồn: `IIP506 - Bug Report.xlsx` (sheet `checklist-260528-1530-iip506-fu`).
> Chỉ lọc các case có **Trạng thái = fail** thuộc nhóm màn **Quiz** và **Lesson Summary**.
>
> **Hướng dẫn cho AI:** Đọc từng bug theo thứ tự, fix code, build kiểm tra. Sau khi fix xong **một** bug thì tick vào ô `- [ ]` → `- [x]` ở mục tương ứng (cả ở bảng tổng quan lẫn ở phần chi tiết). Không tick trước khi thực sự fix xong & verify.

---

## Bảng tổng quan

| Done | ID | Nhóm màn | Màn hình | Case check | PIC | Mức độ |
|:---:|:---|:---|:---|:---|:---|:---|
| ☑ | QUIZ-01 | Quiz | Quiz - Start | Check UI khớp design | HongNT | Thiếu màn |
| ☑ | QUIZ-02 | Quiz | Quiz - Start | Mascot done intro → enable CTA | HongNT | Sai flow |
| ☑ | QUIZ-03 | Quiz | Quiz - Read aloud | Phản hồi sau khi user nói xong | HongNT | Thiếu/Update design |
| ☑ | QUIZ-04 | Quiz | Quiz - Sentence build | Check UI khớp design | HongNT | Sai UI |
| ☑ | QUIZ-05 | Quiz | Quiz - Sentence build | Phản hồi sau khi user nói xong | HongNT | Thiếu/Update design |
| ☑ | QUIZ-06 | Quiz | Quiz - End → Summary | Hoàn tất Q5 → Summary | HongNT | Thiếu flow chấm điểm |
| ☑ | QUIZ-07 | Quiz | Quiz - End → Summary | Resume khi `pendingScore` | HongNT | Đã xử lý — tap lesson check `pendingScore` → vào thẳng màn chấm điểm |
| ☑ | LS-01 | Lesson Summary | Lesson Summary / Home | Return Home sau khi hoàn thành lesson | LinhNTN | Không refresh data |
| ☑ | LS-02 | Lesson Summary | Lesson Summary | Score display & next-lesson unlock logic | LinhNTN | Sai data + sai logic |
| ☑ | LS-03 | Lesson Summary | Lesson Summary - Report tab | Overall Score sau khi hoàn thành lesson | LinhNTN | Sai data hiển thị |

---

## Chi tiết các bug — Nhóm Quiz

### - [x] QUIZ-01 · Quiz - Start · Màn Quiz Start chưa được implement

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - Start |
| **Case check** | Check UI khớp design |
| **Preconditions** | Talk vừa end + nhận đủ 5 quiz items |
| **Step / Trigger** | 1. Quan sát màn Quiz Start |
| **Kết quả mong muốn** | Render: mascot fullscreen + text intro "Now let's test what you learned!"; mascot TTS play + lip-sync |
| **Kết quả thực tế** | Chưa có màn này, chỉ đang show thẳng tới màn quiz đầu tiên |
| **Trạng thái** | fail |
| **Note** | — |
| **PIC** | HongNT |

### - [x] QUIZ-02 · Quiz - Start · Mascot đọc intro xong phải auto-navigate Q1

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - Start |
| **Case check** | Mascot done intro → enable CTA |
| **Preconditions** | Mascot đang đọc intro |
| **Step / Trigger** | 1. Đợi mascot đọc xong |
| **Kết quả mong muốn** | Auto-navigate Q1 sau 0.5s |
| **Kết quả thực tế** | Hoàn thành talk → auto chuyển qua quiz Q1 (bỏ qua bước mascot intro của Quiz Start) |
| **Trạng thái** | fail |
| **Note** | — |
| **PIC** | HongNT |

### - [x] QUIZ-03 · Quiz - Read aloud · Thiếu thông báo xác nhận sau khi user nói xong

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - Read aloud |
| **Case check** | (Phản hồi sau khi user nói xong) |
| **Preconditions** | — |
| **Step / Trigger** | User voice xong |
| **Kết quả mong muốn** | Thông báo cho user "Got it — we'll score all your answers when you're done." và gửi text + voice lên cho BE/AI |
| **Kết quả thực tế** | (chưa có — chưa hiển thị thông báo) |
| **Trạng thái** | fail |
| **Note** | **update design** |
| **PIC** | HongNT |

### - [x] QUIZ-04 · Quiz - Sentence build · Vocab chưa được bọc trong dấu nháy kép

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - Sentence build |
| **Case check** | Check UI khớp design |
| **Preconditions** | Q[i] type = "Use it in a sentence" vừa mount |
| **Step / Trigger** | 1. Quan sát màn quiz |
| **Kết quả mong muốn** | Layout: text prompt `Make a sentence using "<word>"` + MIC button bottom |
| **Kết quả thực tế** | Vocab chưa được thể hiện trong nháy kép `" "` |
| **Trạng thái** | fail |
| **Note** | — |
| **PIC** | HongNT |

### - [x] QUIZ-05 · Quiz - Sentence build · Thiếu thông báo xác nhận sau khi user nói xong

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - Sentence build |
| **Case check** | (Phản hồi sau khi user nói xong) |
| **Preconditions** | — |
| **Step / Trigger** | User voice xong |
| **Kết quả mong muốn** | Thông báo cho user "Got it — we'll score all your answers when you're done." và gửi text + voice lên cho BE/AI |
| **Kết quả thực tế** | (chưa có — chưa hiển thị thông báo) |
| **Trạng thái** | fail |
| **Note** | **update design** |
| **PIC** | HongNT |

### - [x] QUIZ-06 · Quiz - End → Summary · Submit Q5 phải sang Loading + call API chấm điểm

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - End → Summary |
| **Case check** | Hoàn tất Q5 → Summary |
| **Preconditions** | Đã submit Q5 |
| **Step / Trigger** | 1. Submit Q5 |
| **Kết quả mong muốn** | Final evaluation; navigate sang Loading call API chấm điểm. Nếu không call được API chấm điểm thì vẫn ở Loading |
| **Kết quả thực tế** | (chưa có flow này) |
| **Trạng thái** | fail |
| **Note** | — |
| **PIC** | HongNT |

### - [x] QUIZ-07 · Quiz - End → Summary · Resume chấm điểm khi `pendingScore = true`

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Quiz - End → Summary |
| **Case check** | Hoàn tất Q5 → Summary |
| **Preconditions** | Đã submit Q5 |
| **Step / Trigger** | 1. Submit Q5 |
| **Kết quả mong muốn** | Nếu đã hoàn thành cả talk và quiz, call API chấm điểm (nếu call lỗi / chưa call) và back ra tại đây. User vào lại Home → vào lại lesson này → mobile check: lesson đã hoàn thành chưa (nếu rồi thì check thêm đã có điểm chưa) → chưa call API chấm điểm thì call lại → vào thẳng Loading → Lesson Summary |
| **Kết quả thực tế** | Đã xử lý: tap lesson `current` ở Home tự fetch lesson detail, nếu `pendingScore == true` thì điều hướng thẳng tới màn chấm điểm (Summary loading) với `pendingScoreConversationId` thay vì cho học lại. ScenarioDetail cũng gate tương tự cho Explore. |
| **Trạng thái** | done |
| **Note** | SDK 0.1.4 đã có `pendingScore` + `pendingScoreConversationId`; map xuống domain `LessonDetail`. |
| **PIC** | HongNT |

---

## Chi tiết các bug — Nhóm Lesson Summary

### - [x] LS-01 · Lesson Summary / Home · Home không refresh Learning Path sau khi hoàn thành lesson

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Lesson Summary / Home |
| **Case check** | Return Home sau khi hoàn thành lesson |
| **Preconditions** | User đã hoàn thành bài học AI Speaking và đang ở màn Lesson Summary |
| **Step / Trigger** | Tap icon X để đóng Lesson Summary và quay về Home |
| **Kết quả mong muốn** | 1. Navigate về Home thành công<br>2. Learning Path ở Home được refresh/update trạng thái bài user vừa học<br>3. Bài vừa hoàn thành hiển thị đúng trạng thái (complete + điểm) |
| **Kết quả thực tế** | Home không update lesson user vừa học ở Learning Path. Lesson chỉ được cập nhật sau khi user thoát app và vào lại |
| **Trạng thái** | fail |
| **Note** | Home chưa call lại API list lesson sau khi user quay về từ Lesson Summary |
| **PIC** | LinhNTN |

### - [x] LS-02 · Lesson Summary · Không hiển thị điểm + sai logic unlock lesson kế tiếp

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Lesson Summary |
| **Case check** | Check score display & next lesson unlock logic |
| **Preconditions** | User hoàn thành 1 bài học AI Speaking, nhưng hệ thống chưa trả điểm hoặc không lấy được điểm của bài vừa học |
| **Step / Trigger** | User hoàn thành click next lesson |
| **Kết quả mong muốn** | 1. Lesson Summary hiển thị đúng điểm của bài vừa hoàn thành<br>2. Nếu chưa có điểm / chưa xác nhận hoàn thành bài học, hệ thống không unlock lesson tiếp theo<br>3. User chỉ học được lesson tiếp theo sau khi bài trước đã hoàn thành và có điểm hợp lệ |
| **Kết quả thực tế** | Lesson Summary không hiển thị điểm, chỉ hiển thị điểm = 0 và nút "Back to Home" — giống màn fallback khi không có điểm. Tuy nhiên user vẫn có thể học lesson tiếp theo, trong khi logic đúng là nếu bài trước chưa hoàn thành và chưa được trả điểm thì không được học bài tiếp theo |
| **Trạng thái** | fail |
| **Note** | Không call API chấm điểm? |
| **PIC** | LinhNTN |

### - [x] LS-03 · Lesson Summary - Report tab · Overall Score hiển thị 0, không cập nhật

| Trường | Nội dung |
|:---|:---|
| **Màn hình** | Lesson Summary - Report tab |
| **Case check** | Check overall score sau khi hoàn thành lesson |
| **Preconditions** | User đã hoàn thành 1 bài học và bài học đã có điểm / kết quả hợp lệ |
| **Step / Trigger** | User click vào màn Profile Dashboard |
| **Kết quả mong muốn** | 1. Profile Dashboard hiển thị đúng điểm Overall Score mới nhất của user<br>2. Overall Score được cập nhật dựa trên kết quả bài học vừa hoàn thành |
| **Kết quả thực tế** | Sau khi user hoàn thành bài học và vào Profile Dashboard, phần Overall Score không được cập nhật và đang hiển thị là 0 |
| **Trạng thái** | fail |
| **Note** | Có vẻ app đã call API dashboard nhưng UI không show đúng dữ liệu Overall Score. Cần check lại toàn bộ Report tab xem hiển thị đúng data chưa |
| **PIC** | LinhNTN |

---

## Tiến độ

- Tổng số bug: **10** (Quiz: 7, Lesson Summary: 3)
- Đã fix: **10 / 10** — QUIZ-01..07 + LS-01/02/03.
