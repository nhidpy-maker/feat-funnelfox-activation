# Glossary

Shared vocabulary so humans and agents use the same words for the same things.
If two people use different words for one concept, pick one here and note the alias.

> Example app: **English Tutor**. Replace these with your app's terms.

| Term | Means | Not to be confused with |
|------|-------|-------------------------|
| **Lesson** | One unit of learning content a user works through (3 parts). | *Session* (a runtime conversation), *Quiz* (the check at the end). |
| **Session** | A live conversation run between the user and the tutor, streamed over SSE. | *Lesson* (the content), *Quiz*. |
| **Quiz** | The scored check that ends a lesson; passing unlocks the next lesson. | *Score* (the number it produces). |
| **Score** | 6-dimension result (IELTS/CEFR-style) produced from a session/quiz. | *Quiz* (the thing scored). |
| **Learning path** | The adaptive sequence of lessons toward a user's target + deadline. | *Lesson* (one node on the path). |
| **Unlock** | The act of making the next lesson available after a passing score. | — |
