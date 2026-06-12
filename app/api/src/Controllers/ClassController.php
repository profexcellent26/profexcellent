<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\TenantContext;

final class ClassController
{
    public function index(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin', 'teacher']);
        $schoolId = TenantContext::schoolId($request);

        $year = isset($request->query['academic_year']) ? trim((string) $request->query['academic_year']) : null;
        $pdo = Database::pdo();
        if ($year !== null && $year !== '') {
            $st = $pdo->prepare(
                'SELECT id, school_id, name, section, grade_level, academic_year, teacher_id, capacity, created_at
                 FROM classes WHERE school_id = ? AND academic_year = ? ORDER BY name, section'
            );
            $st->execute([$schoolId, $year]);
        } else {
            $st = $pdo->prepare(
                'SELECT id, school_id, name, section, grade_level, academic_year, teacher_id, capacity, created_at
                 FROM classes WHERE school_id = ? ORDER BY academic_year DESC, name, section'
            );
            $st->execute([$schoolId]);
        }
        $rows = $st->fetchAll();
        foreach ($rows as &$r) {
            $r['id'] = (int) $r['id'];
            $r['school_id'] = (int) $r['school_id'];
            if ($r['teacher_id'] !== null) {
                $r['teacher_id'] = (int) $r['teacher_id'];
            }
        }
        unset($r);

        Response::success(['classes' => $rows]);
    }

    public function store(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'name' => 'required|min:1',
            'academic_year' => 'required|min:1',
        ]);
        Validator::failIfAny($errors);

        $name = trim((string) $body['name']);
        $section = isset($body['section']) ? trim((string) $body['section']) : '';
        $section = $section === '' ? null : $section;
        $gradeLevel = isset($body['grade_level']) ? trim((string) $body['grade_level']) : '';
        $gradeLevel = $gradeLevel === '' ? null : $gradeLevel;
        $year = trim((string) $body['academic_year']);
        $capacity = isset($body['capacity']) && $body['capacity'] !== '' && $body['capacity'] !== null
            ? (int) $body['capacity']
            : null;
        $teacherId = isset($body['teacher_id']) && $body['teacher_id'] !== '' && $body['teacher_id'] !== null
            ? (int) $body['teacher_id']
            : null;

        $pdo = Database::pdo();
        if ($teacherId !== null) {
            $t = $pdo->prepare(
                'SELECT id FROM users WHERE school_id = ? AND id = ? AND role = ?'
            );
            $t->execute([$schoolId, $teacherId, 'teacher']);
            if (!$t->fetch()) {
                Response::error('teacher_id not found for this school', 422, [
                    'teacher_id' => ['teacher_id must reference a teacher user in this school'],
                ]);
            }
        }

        $pdo->prepare(
            'INSERT INTO classes (school_id, name, section, grade_level, academic_year, teacher_id, capacity)
             VALUES (?, ?, ?, ?, ?, ?, ?)'
        )->execute([
            $schoolId,
            $name,
            $section,
            $gradeLevel,
            $year,
            $teacherId,
            $capacity,
        ]);
        $newId = (int) $pdo->lastInsertId();

        Response::success([
            'id' => $newId,
            'school_id' => $schoolId,
            'name' => $name,
            'section' => $section,
            'grade_level' => $gradeLevel,
            'academic_year' => $year,
            'teacher_id' => $teacherId,
            'capacity' => $capacity,
        ]);
    }
}
