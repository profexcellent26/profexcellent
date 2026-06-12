<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Database;
use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;
use ProfExcellent\Core\Validator;

final class SuperAdminController
{
    public function dashboard(Request $request): void
    {
        $pdo = Database::pdo();

        $totals = $pdo->query(
            "SELECT
                COUNT(*) AS total_schools,
                SUM(status = 'active') AS active_schools,
                SUM(status = 'trial') AS trial_schools
             FROM schools"
        )->fetch();

        $expiringSoon = $pdo->query(
            "SELECT COUNT(*) AS c
             FROM subscriptions
             WHERE end_date IS NOT NULL
               AND status IN ('active', 'trialing')
               AND DATEDIFF(end_date, CURDATE()) BETWEEN 0 AND 7"
        )->fetch();

        $rev = $pdo->query(
            "SELECT
                COALESCE(SUM(CASE WHEN si.status = 'paid' AND si.period_end >= CURDATE() THEN si.amount ELSE 0 END), 0) AS mrr
             FROM subscription_invoices si"
        )->fetch();

        $byPlan = $pdo->query(
            "SELECT p.name AS plan_name,
                    COUNT(s.id) AS count,
                    COALESCE(SUM(CASE WHEN si.status = 'paid' THEN si.amount ELSE 0 END), 0) AS revenue
             FROM plans p
             LEFT JOIN subscriptions s ON s.plan_id = p.id
             LEFT JOIN subscription_invoices si ON si.subscription_id = s.id
             GROUP BY p.id, p.name
             ORDER BY revenue DESC"
        )->fetchAll();

        $signups = $pdo->query(
            "SELECT s.id, s.name, p.name AS plan_name, u.email AS admin_email, s.created_at
             FROM schools s
             LEFT JOIN plans p ON p.id = s.plan_id
             LEFT JOIN users u ON u.school_id = s.id AND u.role = 'school_admin'
             ORDER BY s.created_at DESC
             LIMIT 10"
        )->fetchAll();

        $expiringRows = $pdo->query(
            "SELECT s.school_id, sc.name AS school_name, p.name AS plan_name, s.end_date,
                    DATEDIFF(s.end_date, CURDATE()) AS days_remaining
             FROM subscriptions s
             INNER JOIN schools sc ON sc.id = s.school_id
             INNER JOIN plans p ON p.id = s.plan_id
             WHERE s.end_date IS NOT NULL
               AND s.status IN ('active', 'trialing')
               AND DATEDIFF(s.end_date, CURDATE()) BETWEEN 0 AND 7
             ORDER BY s.end_date ASC
             LIMIT 20"
        )->fetchAll();

        $mrr = (float) ($rev['mrr'] ?? 0);
        Response::success([
            'total_schools' => (int) ($totals['total_schools'] ?? 0),
            'active_schools' => (int) ($totals['active_schools'] ?? 0),
            'trial_schools' => (int) ($totals['trial_schools'] ?? 0),
            'expiring_soon_count' => (int) ($expiringSoon['c'] ?? 0),
            'mrr' => $mrr,
            'arr' => $mrr * 12,
            'new_schools_this_month' => (int) count(array_filter($signups, static function (array $r): bool {
                return str_starts_with((string) ($r['created_at'] ?? ''), date('Y-m'));
            })),
            'revenue_by_plan' => $byPlan,
            'recent_signups' => $signups,
            'expiring_subscriptions' => $expiringRows,
        ]);
    }

    public function schools(Request $request): void
    {
        $status = isset($request->query['status']) ? trim((string) $request->query['status']) : '';
        $planId = isset($request->query['plan_id']) ? (int) $request->query['plan_id'] : 0;
        $search = isset($request->query['search']) ? trim((string) $request->query['search']) : '';
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;

        $where = ['1=1'];
        $params = [];
        if ($status !== '') {
            $where[] = 'sc.status = ?';
            $params[] = $status;
        }
        if ($planId > 0) {
            $where[] = 'sc.plan_id = ?';
            $params[] = $planId;
        }
        if ($search !== '') {
            $where[] = '(sc.name LIKE ? OR sc.domain LIKE ?)';
            $params[] = "%{$search}%";
            $params[] = "%{$search}%";
        }
        $sqlWhere = implode(' AND ', $where);

        $pdo = Database::pdo();
        $count = $pdo->prepare("SELECT COUNT(*) FROM schools sc WHERE {$sqlWhere}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();
        $lastPage = max(1, (int) ceil($total / $perPage));

        $st = $pdo->prepare(
            "SELECT sc.id, sc.name, sc.domain, sc.status, sc.created_at, sc.plan_id,
                    p.name AS plan_name, p.price_monthly,
                    (SELECT COUNT(*) FROM users u WHERE u.school_id = sc.id AND u.role = 'student') AS student_count,
                    (SELECT COUNT(*) FROM users u WHERE u.school_id = sc.id AND u.role = 'teacher') AS teacher_count,
                    (SELECT end_date FROM subscriptions s WHERE s.school_id = sc.id ORDER BY s.id DESC LIMIT 1) AS subscription_end
             FROM schools sc
             LEFT JOIN plans p ON p.id = sc.plan_id
             WHERE {$sqlWhere}
             ORDER BY sc.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $st->execute($params);
        $rows = $st->fetchAll();

        Response::successList($rows, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
        ]);
    }

    public function schoolDetail(Request $request): void
    {
        $schoolId = (int) ($request->routeParams['id'] ?? 0);
        if ($schoolId < 1) {
            Response::error('Invalid school id', 400);
        }

        $pdo = Database::pdo();
        $schoolSt = $pdo->prepare(
            'SELECT sc.id, sc.name, sc.slug, sc.domain, sc.status, sc.created_at, sc.plan_id,
                    p.name AS plan_name
             FROM schools sc
             LEFT JOIN plans p ON p.id = sc.plan_id
             WHERE sc.id = ?'
        );
        $schoolSt->execute([$schoolId]);
        $school = $schoolSt->fetch();
        if (!$school) {
            Response::error('School not found', 404);
        }

        $adminSt = $pdo->prepare(
            "SELECT id, school_id, name, email, status
             FROM users
             WHERE school_id = ? AND role = 'school_admin'
             ORDER BY id ASC
             LIMIT 1"
        );
        $adminSt->execute([$schoolId]);
        $admin = $adminSt->fetch();

        $subSt = $pdo->prepare(
            "SELECT s.id, s.school_id, s.plan_id, s.start_date, s.end_date, s.status,
                    p.name AS plan_name, p.price_monthly, p.price_yearly, p.max_students,
                    p.max_teachers, p.max_storage_gb, p.features_json, p.trial_days, p.sort_order
             FROM subscriptions s
             INNER JOIN plans p ON p.id = s.plan_id
             WHERE s.school_id = ?
             ORDER BY s.id DESC
             LIMIT 1"
        );
        $subSt->execute([$schoolId]);
        $sub = $subSt->fetch();
        if ($sub) {
            $sub['plan'] = $this->planPayload($sub);
        }

        $usageSt = $pdo->prepare(
            "SELECT student_count, teacher_count, staff_count, storage_used_mb, active_users_today, recorded_date
             FROM school_usage_stats
             WHERE school_id = ?
             ORDER BY recorded_date DESC
             LIMIT 1"
        );
        $usageSt->execute([$schoolId]);
        $usage = $usageSt->fetch() ?: [
            'student_count' => 0,
            'teacher_count' => 0,
            'staff_count' => 0,
            'storage_used_mb' => 0,
            'active_users_today' => 0,
            'recorded_date' => null,
        ];

        $invSt = $pdo->prepare(
            "SELECT id, invoice_number, amount, currency, period_start, period_end, status, payment_method, paid_at, due_date
             FROM subscription_invoices
             WHERE school_id = ?
             ORDER BY id DESC
             LIMIT 20"
        );
        $invSt->execute([$schoolId]);
        $invoices = $invSt->fetchAll();

        Response::success([
            'school' => $school,
            'admin_user' => $admin ?: (object) [],
            'subscription' => $sub ?: (object) [],
            'usage_stats' => $usage,
            'invoices' => $invoices,
        ]);
    }

    public function updateStatus(Request $request): void
    {
        $schoolId = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'status' => 'required|in:trial,active,suspended,cancelled',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE schools SET status = ? WHERE id = ?');
        $st->execute([(string) $body['status'], $schoolId]);
        if ($st->rowCount() === 0) {
            Response::error('School not found', 404);
        }

        Response::success(['updated' => true]);
    }

    public function changePlan(Request $request): void
    {
        $schoolId = (int) ($request->routeParams['id'] ?? 0);
        $body = $request->json();
        $errors = Validator::validate($body, [
            'plan_id' => 'required|int',
            'override_until' => 'date',
        ]);
        Validator::failIfAny($errors);

        $planId = (int) $body['plan_id'];
        $overrideUntil = isset($body['override_until']) && $body['override_until'] !== ''
            ? (string) $body['override_until']
            : null;

        $pdo = Database::pdo();
        $planChk = $pdo->prepare('SELECT id FROM plans WHERE id = ?');
        $planChk->execute([$planId]);
        if (!$planChk->fetch()) {
            Response::error('Plan not found', 404);
        }

        $pdo->prepare('UPDATE schools SET plan_id = ? WHERE id = ?')->execute([$planId, $schoolId]);

        $subSt = $pdo->prepare(
            'SELECT id FROM subscriptions WHERE school_id = ? ORDER BY id DESC LIMIT 1'
        );
        $subSt->execute([$schoolId]);
        $sub = $subSt->fetch();
        if ($sub) {
            $endDate = $overrideUntil ?: date('Y-m-d', strtotime('+1 year'));
            $pdo->prepare('UPDATE subscriptions SET plan_id = ?, end_date = ?, status = ? WHERE id = ?')
                ->execute([$planId, $endDate, 'active', (int) $sub['id']]);
        } else {
            $pdo->prepare(
                'INSERT INTO subscriptions (school_id, plan_id, start_date, end_date, status)
                 VALUES (?, ?, CURDATE(), ?, ?)'
            )->execute([$schoolId, $planId, $overrideUntil ?: date('Y-m-d', strtotime('+1 year')), 'active']);
        }

        Response::success(['updated' => true]);
    }

    public function subscriptions(Request $request): void
    {
        $status = isset($request->query['status']) ? trim((string) $request->query['status']) : '';
        $expiringInDays = isset($request->query['expiring_in_days']) ? (int) $request->query['expiring_in_days'] : 0;
        $schoolId = isset($request->query['school_id']) ? (int) $request->query['school_id'] : 0;
        $page = max(1, (int) ($request->query['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($request->query['per_page'] ?? 20)));
        $offset = ($page - 1) * $perPage;

        $where = ['1=1'];
        $params = [];
        if ($status !== '') {
            $where[] = 's.status = ?';
            $params[] = $status;
        }
        if ($expiringInDays > 0) {
            $where[] = 's.end_date IS NOT NULL AND DATEDIFF(s.end_date, CURDATE()) BETWEEN 0 AND ?';
            $params[] = $expiringInDays;
        }
        if ($schoolId > 0) {
            $where[] = 's.school_id = ?';
            $params[] = $schoolId;
        }
        $sqlWhere = implode(' AND ', $where);

        $pdo = Database::pdo();
        $count = $pdo->prepare("SELECT COUNT(*) FROM subscriptions s WHERE {$sqlWhere}");
        $count->execute($params);
        $total = (int) $count->fetchColumn();
        $lastPage = max(1, (int) ceil($total / $perPage));

        $st = $pdo->prepare(
            "SELECT s.id, s.school_id, s.plan_id, s.status, s.start_date, s.end_date,
                    sc.name AS school_name,
                    p.name AS plan_name, p.price_monthly, p.price_yearly,
                    p.max_students, p.max_teachers, p.max_storage_gb, p.features_json, p.trial_days, p.sort_order
             FROM subscriptions s
             INNER JOIN schools sc ON sc.id = s.school_id
             INNER JOIN plans p ON p.id = s.plan_id
             WHERE {$sqlWhere}
             ORDER BY s.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $st->execute($params);
        $rows = $st->fetchAll();

        foreach ($rows as &$row) {
            $row['plan'] = $this->planPayload($row);
            $row['days_remaining'] = $row['end_date'] !== null
                ? (int) floor((strtotime((string) $row['end_date']) - time()) / 86400)
                : null;
        }
        unset($row);

        Response::successList($rows, [
            'current_page' => $page,
            'last_page' => $lastPage,
            'total' => $total,
        ]);
    }

    public function updateSubscription(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }

        $body = $request->json();
        $status = isset($body['status']) ? (string) $body['status'] : null;
        $endDate = isset($body['end_date']) ? (string) $body['end_date'] : null;

        if ($status === null && $endDate === null) {
            Response::error('No fields to update', 422);
        }

        $updates = [];
        $params = [];
        if ($status !== null && $status !== '') {
            $updates[] = 'status = ?';
            $params[] = $status;
        }
        if ($endDate !== null && $endDate !== '') {
            $updates[] = 'end_date = ?';
            $params[] = $endDate;
        }
        $params[] = $id;

        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE subscriptions SET ' . implode(', ', $updates) . ' WHERE id = ?');
        $st->execute($params);
        if ($st->rowCount() === 0) {
            Response::error('Subscription not found', 404);
        }

        Response::success(['updated' => true]);
    }

    public function manualSubscription(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'school_id' => 'required|int',
            'plan_id' => 'required|int',
            'start_date' => 'required|date',
            'end_date' => 'required|date',
            'amount' => 'required',
            'payment_method' => 'required|in:stripe,paypal,bank,manual',
        ]);
        Validator::failIfAny($errors);

        $schoolId = (int) $body['school_id'];
        $planId = (int) $body['plan_id'];
        $startDate = (string) $body['start_date'];
        $endDate = (string) $body['end_date'];
        $amount = (float) $body['amount'];
        $paymentMethod = (string) $body['payment_method'];
        $reference = isset($body['reference']) ? (string) $body['reference'] : null;

        $pdo = Database::pdo();
        $sch = $pdo->prepare('SELECT id FROM schools WHERE id = ?');
        $sch->execute([$schoolId]);
        if (!$sch->fetch()) {
            Response::error('School not found', 404);
        }
        $pl = $pdo->prepare('SELECT id FROM plans WHERE id = ?');
        $pl->execute([$planId]);
        if (!$pl->fetch()) {
            Response::error('Plan not found', 404);
        }

        $subSt = $pdo->prepare(
            'INSERT INTO subscriptions (school_id, plan_id, start_date, end_date, status)
             VALUES (?, ?, ?, ?, ?)'
        );
        $subSt->execute([$schoolId, $planId, $startDate, $endDate, 'active']);
        $subscriptionId = (int) $pdo->lastInsertId();

        $inv = $pdo->prepare(
            'INSERT INTO subscription_invoices
                (school_id, subscription_id, amount, currency, period_start, period_end, status, payment_method, transaction_reference, due_date, paid_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW())'
        );
        $inv->execute([
            $schoolId,
            $subscriptionId,
            $amount,
            'MAD',
            $startDate,
            $endDate,
            'paid',
            $paymentMethod,
            $reference,
            $startDate,
        ]);

        $invoiceId = (int) $pdo->lastInsertId();
        Response::success([
            'subscription_id' => $subscriptionId,
            'invoice_id' => $invoiceId,
        ]);
    }

    public function revenue(Request $request): void
    {
        $year = max(2000, (int) ($request->query['year'] ?? date('Y')));
        $month = max(1, min(12, (int) ($request->query['month'] ?? date('n'))));

        $pdo = Database::pdo();
        $mrrSt = $pdo->prepare(
            'SELECT COALESCE(SUM(amount), 0) AS mrr
             FROM subscription_invoices
             WHERE status = ? AND YEAR(period_start) = ? AND MONTH(period_start) = ?'
        );
        $mrrSt->execute(['paid', $year, $month]);
        $mrr = (float) ($mrrSt->fetch()['mrr'] ?? 0);

        $monthsSt = $pdo->prepare(
            "SELECT MONTH(period_start) AS month, YEAR(period_start) AS year, COALESCE(SUM(amount), 0) AS revenue
             FROM subscription_invoices
             WHERE status = ? AND YEAR(period_start) = ?
             GROUP BY YEAR(period_start), MONTH(period_start)
             ORDER BY month ASC"
        );
        $monthsSt->execute(['paid', $year]);
        $monthly = $monthsSt->fetchAll();

        $byPlanSt = $pdo->prepare(
            "SELECT p.name AS plan_name, COALESCE(SUM(si.amount), 0) AS revenue, COUNT(DISTINCT s.school_id) AS count
             FROM plans p
             LEFT JOIN subscriptions s ON s.plan_id = p.id
             LEFT JOIN subscription_invoices si ON si.subscription_id = s.id AND si.status = 'paid'
             GROUP BY p.id, p.name
             ORDER BY revenue DESC"
        );
        $byPlanSt->execute();
        $byPlan = $byPlanSt->fetchAll();

        Response::success([
            'mrr' => $mrr,
            'arr' => $mrr * 12,
            'churn_rate' => 0.0,
            'growth_rate' => 0.0,
            'monthly_breakdown' => $monthly,
            'revenue_by_plan' => $byPlan,
        ]);
    }

    public function plans(Request $request): void
    {
        $pdo = Database::pdo();
        $st = $pdo->query(
            'SELECT id, name, description, price_monthly, price_yearly, max_students, max_teachers,
                    max_storage_gb, features_json, trial_days, is_visible, sort_order
             FROM plans
             ORDER BY sort_order, id'
        );
        $rows = $st->fetchAll();
        $items = [];
        foreach ($rows as $row) {
            $items[] = $this->planPayload($row);
        }
        Response::success($items);
    }

    public function createPlan(Request $request): void
    {
        $body = $request->json();
        $errors = Validator::validate($body, [
            'name' => 'required|min:2',
            'price_monthly' => 'required',
            'price_yearly' => 'required',
        ]);
        Validator::failIfAny($errors);

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'INSERT INTO plans
                (name, slug, description, price_monthly, price_yearly, max_students, max_teachers, max_storage_gb, features_json, trial_days, is_visible, sort_order)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $slug = $this->slugify((string) $body['name']);
        $features = isset($body['features_json']) && is_array($body['features_json'])
            ? json_encode($body['features_json'], JSON_UNESCAPED_UNICODE)
            : json_encode([], JSON_UNESCAPED_UNICODE);
        $st->execute([
            (string) $body['name'],
            $slug . '-' . time(),
            (string) ($body['description'] ?? ''),
            (float) $body['price_monthly'],
            (float) $body['price_yearly'],
            isset($body['max_students']) && $body['max_students'] !== null ? (int) $body['max_students'] : null,
            isset($body['max_teachers']) && $body['max_teachers'] !== null ? (int) $body['max_teachers'] : null,
            (int) ($body['max_storage_gb'] ?? 5),
            $features,
            (int) ($body['trial_days'] ?? 30),
            !empty($body['is_visible']) ? 1 : 0,
            (int) ($body['sort_order'] ?? 0),
        ]);

        Response::success(['id' => (int) $pdo->lastInsertId()], 201);
    }

    public function updatePlan(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }

        $body = $request->json();
        $features = isset($body['features_json']) && is_array($body['features_json'])
            ? json_encode($body['features_json'], JSON_UNESCAPED_UNICODE)
            : json_encode([], JSON_UNESCAPED_UNICODE);

        $pdo = Database::pdo();
        $st = $pdo->prepare(
            'UPDATE plans
             SET name = ?, description = ?, price_monthly = ?, price_yearly = ?,
                 max_students = ?, max_teachers = ?, max_storage_gb = ?, features_json = ?,
                 trial_days = ?, is_visible = ?, sort_order = ?
             WHERE id = ?'
        );
        $st->execute([
            (string) ($body['name'] ?? ''),
            (string) ($body['description'] ?? ''),
            (float) ($body['price_monthly'] ?? 0),
            (float) ($body['price_yearly'] ?? 0),
            isset($body['max_students']) && $body['max_students'] !== null ? (int) $body['max_students'] : null,
            isset($body['max_teachers']) && $body['max_teachers'] !== null ? (int) $body['max_teachers'] : null,
            (int) ($body['max_storage_gb'] ?? 5),
            $features,
            (int) ($body['trial_days'] ?? 30),
            !empty($body['is_visible']) ? 1 : 0,
            (int) ($body['sort_order'] ?? 0),
            $id,
        ]);

        if ($st->rowCount() === 0) {
            Response::error('Plan not found', 404);
        }
        Response::success(['updated' => true]);
    }

    public function deletePlan(Request $request): void
    {
        $id = (int) ($request->routeParams['id'] ?? 0);
        if ($id < 1) {
            Response::error('Invalid id', 400);
        }
        $pdo = Database::pdo();
        $st = $pdo->prepare('UPDATE plans SET is_visible = 0, sort_order = 999 WHERE id = ?');
        $st->execute([$id]);
        if ($st->rowCount() === 0) {
            Response::error('Plan not found', 404);
        }
        Response::success(['deleted' => true]);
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
            'description' => (string) ($row['description'] ?? ''),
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

    private function slugify(string $value): string
    {
        $slug = strtolower(trim($value));
        $slug = preg_replace('/[^a-z0-9]+/', '-', $slug) ?? '';
        return trim($slug, '-') ?: 'plan';
    }
}

