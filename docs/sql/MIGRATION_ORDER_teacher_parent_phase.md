# Run migrations in this order (same DB)

Apply each file once, in order:

1. `27_teacher_panel.sql`
2. `28_courses.sql`
3. `29_teacher_lesson_reads.sql`
4. `29_teacher_live_sessions_student_count.sql`
5. `30_homework_submissions.sql`
6. `31_teacher_messages.sql`
7. `32_user_fcm_tokens.sql`
8. `33_parent_children.sql`

Notes:

- Two files share prefix `29_`; both must be applied before `30_`.
- `33_parent_children.sql` alters `users.role` to include `parent` (requires MySQL).
