# reference/ — knowhow tham khảo (KHÔNG ràng buộc)

Đây là tri thức harvest từ các **dự án R&D / prototype / phụ trợ** (không phải app
production). Mục đích: giữ lại ý tưởng, kỹ thuật, thiết kế hay — để tham khảo, **không
phải hợp đồng** mà code production phải tuân.

## Khác `contracts/` thế nào
| | `contracts/` | `reference/` |
|---|---|---|
| Nguồn | App production (1 nguồn sự thật) | Các repo R&D / prototype |
| Tính chất | **Ràng buộc** — feature phải theo | **Tham khảo** — gợi ý, không bắt buộc |
| Ai sửa | PM gác cổng | harvest, PM duyệt |

Mỗi folder con `reference/<tên>/` = một nguồn đã harvest, kèm phần **"⚠️ Khác với production"**
nếu nó mâu thuẫn với `contracts/` — để PM quyết có nâng ý tưởng nào lên production không.
