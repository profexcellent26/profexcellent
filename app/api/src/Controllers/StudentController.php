<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use PDO;
use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\TenantContext;
use TCPDF;

final class StudentController
{
    public function index(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin', 'teacher']);
        $schoolId = TenantContext::schoolId($request);

        $search = isset($request->query['search']) ? trim((string) $request->query['search']) : '';
        $classId = isset($request->query['class_id']) && $request->query['class_id'] !== ''
            ? (int) $request->query['class_id']
            : null;
        $status = isset($request->query['status']) ? (string) $request->query['status'] : null;
        if ($status !== null && $status !== '' && !in_array($status, ['active', 'inactive', 'graduated'], true)) {
            Response::error('Invalid status filter', 422);
        }
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;

        $pdo = Database::pdo();
        $where = ['s.school_id = ?'];
        $params = [$schoolId];
        if ($search !== '') {
            $where[] = '(s.first_name LIKE ? OR s.last_name LIKE ?)';
            $like = '%' . $search . '%';
            $params[] = $like;
            $params[] = $like;
        }
        if ($classId !== null) {
            $where[] = 's.class_id = ?';
            $params[] = $classId;
        }
        if ($status !== null && $status !== '') {
            $where[] = 's.status = ?';
            $params[] = $status;
        }
        $sqlWhere = implode(' AND ', $where);

        $countSt = $pdo->prepare("SELECT COUNT(*) FROM students s WHERE {$sqlWhere}");
        $countSt->execute($params);
        $total = (int) $countSt->fetchColumn();
        $lastPage = max(1, (int) ceil($total / $perPage));

        $listSt = $pdo->prepare(
            "SELECT s.id, s.school_id, s.class_id, s.first_name, s.last_name, s.gender, s.date_of_birth,
                    s.photo_url, s.address, s.enrollment_date, s.status,
                    c.name AS class_name
             FROM students s
             LEFT JOIN classes c ON c.school_id = s.school_id AND c.id = s.class_id
             WHERE {$sqlWhere}
             ORDER BY s.last_name, s.first_name
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $listSt->execute($params);
        $students = $listSt->fetchAll();
        foreach ($students as &$row) {
            $row['id'] = (int) $row['id'];
            $row['school_id'] = (int) $row['school_id'];
            if ($row['class_id'] !== null) {
                $row['class_id'] = (int) $row['class_id'];
            }
        }
        unset($row);

        Response::successList($students, [
            'current_page' => $page,
            'last_page' => $lastPage,
        ]);
    }

    public function show(Request $request): void
    {
        $role = TenantContext::role($request);
        if (!in_array($role, ['school_admin', 'teacher', 'parent'], true)) {
            Response::error('Forbidden', 403);
        }
        $schoolId = TenantContext::schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.id, s.school_id, s.class_id, s.first_name, s.last_name, s.gender, s.date_of_birth,
                    s.photo_url, s.address, s.enrollment_date, s.status, s.medical_notes, s.created_at, s.updated_at,
                    c.name AS class_name
             FROM students s
             LEFT JOIN classes c ON c.school_id = s.school_id AND c.id = s.class_id
             WHERE s.school_id = ? AND s.id = ?'
        );
        $st->execute([$schoolId, $id]);
        $student = $st->fetch();
        if (!$student) {
            Response::error('Student not found', 404);
        }

        if ($role === 'parent') {
            $uid = TenantContext::userId($request);
            $lnk = $pdo->prepare(
                'SELECT 1 FROM parent_student_links WHERE school_id = ? AND student_id = ? AND parent_user_id = ?'
            );
            $lnk->execute([$schoolId, $id, $uid]);
            if (!$lnk->fetch()) {
                Response::error('Forbidden', 403);
            }
        }

        $student['id'] = (int) $student['id'];
        $student['school_id'] = (int) $student['school_id'];
        if ($student['class_id'] !== null) {
            $student['class_id'] = (int) $student['class_id'];
        }

        $parent = null;
        $pst = $pdo->prepare(
            'SELECT id, student_id, school_id, father_name, mother_name, phone_primary, phone_secondary,
                    email, address, occupation, created_at
             FROM student_parents WHERE school_id = ? AND student_id = ? LIMIT 1'
        );
        $pst->execute([$schoolId, $id]);
        $parent = $pst->fetch() ?: null;
        if ($parent) {
            $parent['id'] = (int) $parent['id'];
            $parent['student_id'] = (int) $parent['student_id'];
            $parent['school_id'] = (int) $parent['school_id'];
        }

        $dst = $pdo->prepare(
            'SELECT id, student_id, school_id, document_type, file_name, file_url, uploaded_at
             FROM student_documents WHERE school_id = ? AND student_id = ? ORDER BY uploaded_at DESC'
        );
        $dst->execute([$schoolId, $id]);
        $documents = $dst->fetchAll();
        foreach ($documents as &$d) {
            $d['id'] = (int) $d['id'];
            $d['student_id'] = (int) $d['student_id'];
            $d['school_id'] = (int) $d['school_id'];
        }
        unset($d);

        Response::success([
            'student' => $student,
            'parent' => $parent,
            'documents' => $documents,
        ]);
    }

    public function store(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $body = $request->json();
        $studentIn = $body['student'] ?? null;
        $parentIn = $body['parent'] ?? null;
        if (!is_array($studentIn)) {
            Response::error('student object required', 422);
        }

        $errors = Validator::validate($studentIn, [
            'first_name' => 'required|min:1',
            'last_name' => 'required|min:1',
            'gender' => 'in:male,female',
        ]);
        Validator::failIfAny($errors);

        $gender = (string) ($studentIn['gender'] ?? 'male');
        $classId = isset($studentIn['class_id']) && $studentIn['class_id'] !== '' && $studentIn['class_id'] !== null
            ? (int) $studentIn['class_id']
            : null;

        $pdo = Database::pdo();
        if ($classId !== null) {
            $cc = $pdo->prepare('SELECT id FROM classes WHERE school_id = ? AND id = ?');
            $cc->execute([$schoolId, $classId]);
            if (!$cc->fetch()) {
                Response::error('Class not found for this school', 422);
            }
        }

        $pdo->beginTransaction();
        try {
            $ins = $pdo->prepare(
                'INSERT INTO students (school_id, class_id, first_name, last_name, gender, date_of_birth,
                  photo_url, address, enrollment_date, status, medical_notes)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
            );
            $ins->execute([
                $schoolId,
                $classId,
                trim((string) $studentIn['first_name']),
                trim((string) $studentIn['last_name']),
                $gender,
                $this->nullableDate($studentIn['date_of_birth'] ?? null),
                $this->nullableString($studentIn['photo_url'] ?? null),
                $this->nullableString($studentIn['address'] ?? null),
                $this->nullableDate($studentIn['enrollment_date'] ?? null),
                $this->enumStatus($studentIn['status'] ?? 'active'),
                $this->nullableString($studentIn['medical_notes'] ?? null),
            ]);
            $newId = (int) $pdo->lastInsertId();

            if (is_array($parentIn) && $parentIn !== []) {
                $pdo->prepare(
                    'INSERT INTO student_parents (student_id, school_id, father_name, mother_name, phone_primary,
                      phone_secondary, email, address, occupation)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
                )->execute([
                    $newId,
                    $schoolId,
                    $this->nullableString($parentIn['father_name'] ?? null),
                    $this->nullableString($parentIn['mother_name'] ?? null),
                    $this->nullableString($parentIn['phone_primary'] ?? null),
                    $this->nullableString($parentIn['phone_secondary'] ?? null),
                    $this->nullableString($parentIn['email'] ?? null),
                    $this->nullableString($parentIn['address'] ?? null),
                    $this->nullableString($parentIn['occupation'] ?? null),
                ]);
            }
            $pdo->commit();
        } catch (\Throwable $e) {
            $pdo->rollBack();
            throw $e;
        }

        $request->routeParams['id'] = (string) $newId;
        $this->show($request);
    }

    public function update(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }
        $body = $request->json();
        $studentIn = $body['student'] ?? null;
        $parentIn = $body['parent'] ?? null;

        $pdo = Database::pdo();
        $ex = $pdo->prepare('SELECT id FROM students WHERE school_id = ? AND id = ?');
        $ex->execute([$schoolId, $id]);
        if (!$ex->fetch()) {
            Response::error('Student not found', 404);
        }

        if (is_array($studentIn) && $studentIn !== []) {
            $sets = [];
            $params = [];
            $map = [
                'first_name' => 'first_name',
                'last_name' => 'last_name',
                'gender' => 'gender',
                'date_of_birth' => 'date_of_birth',
                'photo_url' => 'photo_url',
                'address' => 'address',
                'enrollment_date' => 'enrollment_date',
                'status' => 'status',
                'medical_notes' => 'medical_notes',
                'class_id' => 'class_id',
            ];
            foreach ($map as $key => $col) {
                if (!array_key_exists($key, $studentIn)) {
                    continue;
                }
                if ($key === 'class_id') {
                    $cv = $studentIn[$key];
                    if ($cv === null || $cv === '') {
                        $sets[] = 'class_id = NULL';
                    } else {
                        $cid = (int) $cv;
                        $cc = $pdo->prepare('SELECT id FROM classes WHERE school_id = ? AND id = ?');
                        $cc->execute([$schoolId, $cid]);
                        if (!$cc->fetch()) {
                            Response::error('Class not found for this school', 422);
                        }
                        $sets[] = 'class_id = ?';
                        $params[] = $cid;
                    }
                    continue;
                }
                if ($key === 'gender' && $studentIn[$key] !== null && $studentIn[$key] !== '') {
                    if (!in_array((string) $studentIn[$key], ['male', 'female'], true)) {
                        Response::error('Invalid gender', 422);
                    }
                }
                if ($key === 'status' && $studentIn[$key] !== null && $studentIn[$key] !== '') {
                    $studentIn[$key] = $this->enumStatus($studentIn[$key]);
                }
                $sets[] = "{$col} = ?";
                if (in_array($key, ['date_of_birth', 'enrollment_date'], true)) {
                    $params[] = $this->nullableDate($studentIn[$key]);
                } elseif (in_array($key, ['first_name', 'last_name'], true)) {
                    $params[] = trim((string) $studentIn[$key]);
                } else {
                    $params[] = $this->nullableString($studentIn[$key]);
                }
            }
            if ($sets !== []) {
                $params[] = $schoolId;
                $params[] = $id;
                $sql = 'UPDATE students SET ' . implode(', ', $sets) . ' WHERE school_id = ? AND id = ?';
                $pdo->prepare($sql)->execute($params);
            }
        }

        if (is_array($parentIn) && $parentIn !== []) {
            $pst = $pdo->prepare('SELECT id FROM student_parents WHERE school_id = ? AND student_id = ?');
            $pst->execute([$schoolId, $id]);
            $prow = $pst->fetch();
            $fields = ['father_name', 'mother_name', 'phone_primary', 'phone_secondary', 'email', 'address', 'occupation'];
            if ($prow) {
                $sets = [];
                $params = [];
                foreach ($fields as $f) {
                    if (!array_key_exists($f, $parentIn)) {
                        continue;
                    }
                    $sets[] = "{$f} = ?";
                    $params[] = $this->nullableString($parentIn[$f]);
                }
                if ($sets !== []) {
                    $params[] = $schoolId;
                    $params[] = $id;
                    $pdo->prepare(
                        'UPDATE student_parents SET ' . implode(', ', $sets) . ' WHERE school_id = ? AND student_id = ?'
                    )->execute($params);
                }
            } else {
                $pdo->prepare(
                    'INSERT INTO student_parents (student_id, school_id, father_name, mother_name, phone_primary,
                      phone_secondary, email, address, occupation)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
                )->execute([
                    $id,
                    $schoolId,
                    $this->nullableString($parentIn['father_name'] ?? null),
                    $this->nullableString($parentIn['mother_name'] ?? null),
                    $this->nullableString($parentIn['phone_primary'] ?? null),
                    $this->nullableString($parentIn['phone_secondary'] ?? null),
                    $this->nullableString($parentIn['email'] ?? null),
                    $this->nullableString($parentIn['address'] ?? null),
                    $this->nullableString($parentIn['occupation'] ?? null),
                ]);
            }
        }

        $this->show($request);
    }

    public function destroy(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }
        $pdo = Database::pdo();
        $u = $pdo->prepare('UPDATE students SET status = ? WHERE school_id = ? AND id = ?');
        $u->execute(['inactive', $schoolId, $id]);
        if ($u->rowCount() === 0) {
            Response::error('Student not found', 404);
        }
        Response::success(['deleted' => true, 'id' => $id]);
    }

    public function bulkImport(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);

        if (!isset($_FILES['file']) || !is_uploaded_file($_FILES['file']['tmp_name'])) {
            Response::error('file field required (multipart/form-data)', 422);
        }
        $tmp = $_FILES['file']['tmp_name'];
        $fh = fopen($tmp, 'r');
        if ($fh === false) {
            Response::error('Could not read upload', 400);
        }
        $header = fgetcsv($fh);
        if ($header === false) {
            fclose($fh);
            Response::error('Empty CSV', 422);
        }
        $header = array_map(static fn ($h) => strtolower(trim((string) $h)), $header);
        $required = ['first_name', 'last_name', 'gender'];
        foreach ($required as $r) {
            if (!in_array($r, $header, true)) {
                fclose($fh);
                Response::error('CSV must include columns: ' . implode(', ', $required), 422);
            }
        }

        $pdo = Database::pdo();
        $imported = 0;
        $failed = 0;
        $errors = [];
        $rowNum = 1;
        while (($row = fgetcsv($fh)) !== false) {
            $rowNum++;
            if ($row === [null] || $row === []) {
                continue;
            }
            $data = [];
            foreach ($header as $i => $col) {
                $data[$col] = $row[$i] ?? '';
            }
            $fn = trim((string) ($data['first_name'] ?? ''));
            $ln = trim((string) ($data['last_name'] ?? ''));
            $g = strtolower(trim((string) ($data['gender'] ?? '')));
            if ($fn === '' || $ln === '' || !in_array($g, ['male', 'female'], true)) {
                $failed++;
                $errors[] = "row {$rowNum}: invalid first_name, last_name, or gender";
                continue;
            }
            $classId = null;
            if (isset($data['class_id']) && $data['class_id'] !== '') {
                $classId = (int) $data['class_id'];
                $cc = $pdo->prepare('SELECT id FROM classes WHERE school_id = ? AND id = ?');
                $cc->execute([$schoolId, $classId]);
                if (!$cc->fetch()) {
                    $failed++;
                    $errors[] = "row {$rowNum}: class_id not found";
                    continue;
                }
            }
            try {
                $ins = $pdo->prepare(
                    'INSERT INTO students (school_id, class_id, first_name, last_name, gender, date_of_birth,
                      photo_url, address, enrollment_date, status)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
                );
                $dob = $this->parseCsvDate($data['date_of_birth'] ?? null);
                $enr = $this->parseCsvDate($data['enrollment_date'] ?? null);
                if ($dob === false || $enr === false) {
                    $failed++;
                    $errors[] = "row {$rowNum}: invalid date_of_birth or enrollment_date (use YYYY-MM-DD)";
                    continue;
                }
                $ins->execute([
                    $schoolId,
                    $classId,
                    $fn,
                    $ln,
                    $g,
                    $dob,
                    $this->nullableString($data['photo_url'] ?? null),
                    $this->nullableString($data['address'] ?? null),
                    $enr,
                    $this->enumStatus($data['status'] ?? 'active'),
                ]);
                $newId = (int) $pdo->lastInsertId();
                if (!empty($data['father_name']) || !empty($data['mother_name']) || !empty($data['parent_email'])) {
                    $pdo->prepare(
                        'INSERT INTO student_parents (student_id, school_id, father_name, mother_name, phone_primary,
                          phone_secondary, email, address, occupation)
                         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
                    )->execute([
                        $newId,
                        $schoolId,
                        $this->nullableString($data['father_name'] ?? null),
                        $this->nullableString($data['mother_name'] ?? null),
                        $this->nullableString($data['phone_primary'] ?? null),
                        $this->nullableString($data['phone_secondary'] ?? null),
                        $this->nullableString($data['parent_email'] ?? $data['email'] ?? null),
                        $this->nullableString($data['parent_address'] ?? null),
                        $this->nullableString($data['occupation'] ?? null),
                    ]);
                }
                $imported++;
            } catch (\Throwable $e) {
                $failed++;
                $errors[] = "row {$rowNum}: " . $e->getMessage();
            }
        }
        fclose($fh);

        Response::success([
            'imported' => $imported,
            'failed' => $failed,
            'errors' => $errors,
        ]);
    }

    public function uploadDocument(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $studentId = (int) ($request->routeParams['id'] ?? 0);
        if ($studentId < 1) {
            Response::error('Invalid id', 400);
        }

        $pdo = Database::pdo();
        $ex = $pdo->prepare('SELECT id FROM students WHERE school_id = ? AND id = ?');
        $ex->execute([$schoolId, $studentId]);
        if (!$ex->fetch()) {
            Response::error('Student not found', 404);
        }

        $docTypeRaw = trim((string) ($_POST['document_type'] ?? ''));
        $allowed = ['birth_cert', 'id', 'photo', 'other'];
        if ($docTypeRaw === '') {
            Response::error('document_type is required', 422, [
                'document_type' => ['document_type is required'],
            ]);
        }
        $aliases = [
            'birth_certificate' => 'birth_cert',
            'national_id' => 'id',
        ];
        if (isset($aliases[$docTypeRaw])) {
            $docTypeRaw = $aliases[$docTypeRaw];
        }
        if (!in_array($docTypeRaw, $allowed, true)) {
            Response::error('Invalid document_type', 422, [
                'document_type' => ['must be one of: ' . implode(', ', $allowed)],
            ]);
        }

        $tmp = $_FILES['file']['tmp_name'] ?? null;
        if ($tmp === null || !is_uploaded_file($tmp)) {
            Response::error('file field required (multipart/form-data)', 422, [
                'file' => ['file is required'],
            ]);
        }

        $origName = (string) ($_FILES['file']['name'] ?? 'upload.bin');
        $safeBase = preg_replace('/[^a-zA-Z0-9._-]+/', '_', basename($origName)) ?: 'upload.bin';
        $unique = bin2hex(random_bytes(8));
        $storedName = $unique . '_' . $safeBase;

        $storageRoot = dirname(__DIR__, 2) . '/storage/uploads/students/' . $schoolId . '/' . $studentId;
        if (!is_dir($storageRoot) && !mkdir($storageRoot, 0755, true) && !is_dir($storageRoot)) {
            Response::error('Could not create upload directory', 500);
        }
        $fullPath = $storageRoot . '/' . $storedName;
        if (!move_uploaded_file($tmp, $fullPath)) {
            Response::error('Could not save uploaded file', 500);
        }

        $publicBase = rtrim(
            (string) ($_ENV['STORAGE_PUBLIC_URL'] ?? $_ENV['PUBLIC_UPLOAD_URL_BASE'] ?? $_ENV['APP_URL'] ?? ''),
            '/'
        );
        if ($publicBase === '') {
            $publicBase = 'http://localhost';
        }
        $relative = '/uploads/students/' . $schoolId . '/' . $studentId . '/' . $storedName;
        $fileUrl = $publicBase . $relative;

        $pdo->prepare(
            'INSERT INTO student_documents (student_id, school_id, document_type, file_name, file_url)
             VALUES (?, ?, ?, ?, ?)'
        )->execute([$studentId, $schoolId, $docTypeRaw, $origName, $fileUrl]);

        $newId = (int) $pdo->lastInsertId();
        Response::success([
            'id' => $newId,
            'student_id' => $studentId,
            'document_type' => $docTypeRaw,
            'file_name' => $origName,
            'file_url' => $fileUrl,
        ]);
    }

    public function idCardPdf(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin', 'teacher']);
        $schoolId = TenantContext::schoolId($request);
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.first_name, s.last_name, s.gender, s.date_of_birth, s.photo_url, s.enrollment_date,
                    s.id, c.name AS class_name, sc.name AS school_name
             FROM students s
             LEFT JOIN classes c ON c.school_id = s.school_id AND c.id = s.class_id
             INNER JOIN schools sc ON sc.id = s.school_id
             WHERE s.school_id = ? AND s.id = ?'
        );
        $st->execute([$schoolId, $id]);
        $row = $st->fetch();
        if (!$row) {
            Response::error('Student not found', 404);
        }

        $pdf = new TCPDF('L', 'unit', [86, 54], true, 'UTF-8', false);
        $pdf->SetCreator('ProfExcellent');
        $pdf->SetTitle('Student ID');
        $pdf->setPrintHeader(false);
        $pdf->setPrintFooter(false);
        $pdf->AddPage();
        $pdf->SetFont('helvetica', 'B', 12);
        $pdf->Cell(0, 6, (string) $row['school_name'], 0, 1, 'C');
        $pdf->SetFont('helvetica', '', 10);
        $pdf->Cell(0, 5, 'Student ID Card', 0, 1, 'C');
        $pdf->Ln(2);
        $pdf->SetFont('helvetica', 'B', 11);
        $pdf->Cell(0, 5, $row['first_name'] . ' ' . $row['last_name'], 0, 1);
        $pdf->SetFont('helvetica', '', 9);
        $pdf->Cell(0, 4, 'ID: ' . $row['id'] . ' | Class: ' . ($row['class_name'] ?? '—'), 0, 1);
        $pdf->Cell(0, 4, 'DOB: ' . ($row['date_of_birth'] ?? '—') . ' | Gender: ' . $row['gender'], 0, 1);

        $binary = $pdf->Output('', 'S');
        if (!is_string($binary)) {
            Response::error('PDF generation failed', 500);
        }
        Response::pdf($binary, 'student-' . $id . '.pdf');
    }

    private function nullableString(mixed $v): ?string
    {
        if ($v === null || $v === '') {
            return null;
        }
        return (string) $v;
    }

    private function nullableDate(mixed $v): ?string
    {
        if ($v === null || $v === '') {
            return null;
        }
        $s = trim((string) $v);
        $dt = \DateTimeImmutable::createFromFormat('Y-m-d', $s);
        if ($dt && $dt->format('Y-m-d') === $s) {
            return $s;
        }
        Response::error('Invalid date format, use YYYY-MM-DD', 422);
    }

    private function enumStatus(mixed $v): string
    {
        $s = (string) $v;
        if (!in_array($s, ['active', 'inactive', 'graduated'], true)) {
            return 'active';
        }
        return $s;
    }

    /** @return string|null|false null if empty, false if invalid */
    private function parseCsvDate(mixed $v): string|null|false
    {
        if ($v === null || trim((string) $v) === '') {
            return null;
        }
        $s = trim((string) $v);
        $dt = \DateTimeImmutable::createFromFormat('Y-m-d', $s);
        if ($dt && $dt->format('Y-m-d') === $s) {
            return $s;
        }
        return false;
    }
}
