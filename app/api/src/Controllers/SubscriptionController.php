<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;
use ProfExcellent\Services\TenantContext;

final class SubscriptionController
{
    public function current(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);
        $querySchoolId = isset($request->query['school_id']) ? (int) $request->query['school_id'] : $schoolId;
        if ($querySchoolId !== $schoolId) {
            Response::error('Forbidden', 403);
        }

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'SELECT s.id, s.school_id, s.plan_id, s.status, s.start_date, s.end_date,
                    p.id AS p_id, p.name AS p_name, p.price_monthly, p.price_yearly,
                    p.max_students, p.max_teachers, p.max_storage_gb, p.features_json, p.trial_days, p.sort_order
             FROM subscriptions s
             INNER JOIN plans p ON p.id = s.plan_id
             WHERE s.school_id = ?
             ORDER BY s.id DESC
             LIMIT 1'
        );
        $st->execute([$schoolId]);
        $sub = $st->fetch();
        if (!$sub) {
            Response::error('Subscription not found', 404);
        }

        $daysRemaining = null;
        if (!empty($sub['end_date'])) {
            $daysRemaining = (int) floor((strtotime((string) $sub['end_date']) - time()) / 86400);
        }

        $usageSt = $pdo->prepare(
            'SELECT student_count, teacher_count, storage_used_mb
             FROM school_usage_stats
             WHERE school_id = ?
             ORDER BY recorded_date DESC
             LIMIT 1'
        );
        $usageSt->execute([$schoolId]);
        $usage = $usageSt->fetch();
        $studentCount = (int) ($usage['student_count'] ?? 0);
        $teacherCount = (int) ($usage['teacher_count'] ?? 0);
        $storageMb = (int) ($usage['storage_used_mb'] ?? 0);

        $rawStatus = (string) $sub['status'];
        $mapped = match ($rawStatus) {
            'trialing' => 'trial',
            'past_due' => 'expired',
            'cancelled' => 'suspended',
            default => $rawStatus === 'active' ? 'active' : $rawStatus,
        };

        Response::success([
            'id' => (int) $sub['id'],
            'school_id' => (int) $sub['school_id'],
            'plan_id' => (int) $sub['plan_id'],
            'plan' => $this->planPayload($sub),
            'status' => $mapped,
            'start_date' => $sub['start_date'],
            'end_date' => $sub['end_date'],
            'days_remaining' => $daysRemaining,
            'student_count' => $studentCount,
            'teacher_count' => $teacherCount,
            'storage_used_mb' => $storageMb,
        ]);
    }

    public function plans(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        TenantContext::schoolId($request);

        $pdo = Database::pdo();
        $st = $pdo->query(
            'SELECT id, name, price_monthly, price_yearly, max_students, max_teachers,
                    max_storage_gb, features_json, trial_days, sort_order, is_visible
             FROM plans
             WHERE is_visible = 1
             ORDER BY sort_order, id'
        );
        $rows = $st->fetchAll();
        $items = [];
        foreach ($rows as $row) {
            $items[] = $this->planPayload($row);
        }

        Response::success($items);
    }

    public function upgrade(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);

        $body = $request->json();
        $errors = Validator::validate($body, [
            'plan_id' => 'required|int',
            'billing_period' => 'required|in:monthly,annual',
            'payment_method' => 'required|in:stripe,paypal,bank,manual',
        ]);
        Validator::failIfAny($errors);

        $planId = (int) $body['plan_id'];
        $billing = (string) $body['billing_period'];
        $paymentMethod = (string) $body['payment_method'];

        $pdo = Database::pdo();
        $pl = $pdo->prepare('SELECT id, price_monthly, price_yearly FROM plans WHERE id = ?');
        $pl->execute([$planId]);
        $plan = $pl->fetch();
        if (!$plan) {
            Response::error('Plan not found', 404);
        }

        $today = date('Y-m-d');
        $endDate = $billing === 'annual'
            ? date('Y-m-d', strtotime('+1 year'))
            : date('Y-m-d', strtotime('+1 month'));

        $ins = $pdo->prepare(
            'INSERT INTO subscriptions (school_id, plan_id, start_date, end_date, status)
             VALUES (?, ?, ?, ?, ?)'
        );
        $ins->execute([$schoolId, $planId, $today, $endDate, 'active']);
        $subscriptionId = (int) $pdo->lastInsertId();

        $amount = $billing === 'annual'
            ? (float) $plan['price_yearly']
            : (float) $plan['price_monthly'];

        $inv = $pdo->prepare(
            'INSERT INTO subscription_invoices
                (school_id, subscription_id, amount, currency, period_start, period_end, status, payment_method, due_date, paid_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $inv->execute([
            $schoolId,
            $subscriptionId,
            $amount,
            'MAD',
            $today,
            $endDate,
            'paid',
            $paymentMethod,
            $today,
        ]);
        $invoiceId = (int) $pdo->lastInsertId();

        $subSt = $pdo->prepare(
            'SELECT s.id, s.school_id, s.plan_id, s.status, s.start_date, s.end_date,
                    p.id AS p_id, p.name AS p_name, p.price_monthly, p.price_yearly,
                    p.max_students, p.max_teachers, p.max_storage_gb, p.features_json, p.trial_days, p.sort_order
             FROM subscriptions s
             INNER JOIN plans p ON p.id = s.plan_id
             WHERE s.id = ? AND s.school_id = ?'
        );
        $subSt->execute([$subscriptionId, $schoolId]);
        $sub = $subSt->fetch();

        Response::success([
            'subscription' => [
                'id' => (int) $sub['id'],
                'school_id' => (int) $sub['school_id'],
                'plan_id' => (int) $sub['plan_id'],
                'plan' => $this->planPayload($sub),
                'status' => (string) $sub['status'],
                'start_date' => $sub['start_date'],
                'end_date' => $sub['end_date'],
            ],
            'invoice' => [
                'id' => $invoiceId,
                'amount' => $amount,
            ],
        ]);
    }

    public function invoices(Request $request): void
    {
        TenantContext::assertRole($request, ['school_admin']);
        $schoolId = TenantContext::schoolId($request);

        $querySchoolId = isset($request->query['school_id']) ? (int) $request->query['school_id'] : $schoolId;
        if ($querySchoolId !== $schoolId) {
            Response::error('Forbidden', 403);
        }

        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;

        $pdo = Database::pdo();
        $count = $pdo->prepare('SELECT COUNT(*) FROM subscription_invoices WHERE school_id = ?');
        $count->execute([$schoolId]);
        $total = (int) $count->fetchColumn();
        $lastPage = max(1, (int) ceil($total / $perPage));

        $st = $pdo->prepare(
            "SELECT id, invoice_number, amount, currency, period_start, period_end, status,
                    payment_method, paid_at, due_date
             FROM subscription_invoices
             WHERE school_id = ?
             ORDER BY id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $st->execute([$schoolId]);
        $rows = $st->fetchAll();

        Response::successList($rows, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
        ]);
    }

    /**
     * @param array<string, mixed> $row
     * @return array<string, mixed>
     */
    private function planPayload(array $row): array
    {
        $features = [];
        if (isset($row['features_json']) && $row['features_json'] !== null && $row['features_json'] !== '') {
            $decoded = json_decode((string) $row['features_json'], true);
            if (is_array($decoded)) {
                $features = array_values(array_filter($decoded, static fn ($v): bool => is_string($v)));
            }
        }

        return [
            'id' => isset($row['p_id']) ? (int) $row['p_id'] : (int) $row['id'],
            'name' => (string) ($row['p_name'] ?? $row['name'] ?? ''),
            'price_monthly' => (float) ($row['price_monthly'] ?? 0),
            'price_yearly' => (float) ($row['price_yearly'] ?? 0),
            'max_students' => isset($row['max_students']) ? ($row['max_students'] !== null ? (int) $row['max_students'] : null) : null,
            'max_teachers' => isset($row['max_teachers']) ? ($row['max_teachers'] !== null ? (int) $row['max_teachers'] : null) : null,
            'max_storage_gb' => isset($row['max_storage_gb']) ? (int) $row['max_storage_gb'] : 0,
            'features_json' => $features,
            'trial_days' => isset($row['trial_days']) ? (int) $row['trial_days'] : 0,
            'sort_order' => isset($row['sort_order']) ? (int) $row['sort_order'] : 0,
            'is_visible' => isset($row['is_visible']) ? (bool) $row['is_visible'] : true,
        ];
    }
}

