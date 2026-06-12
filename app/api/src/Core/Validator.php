<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

final class Validator
{
    /**
     * @param array<string, mixed> $data
     * @param array<string, string> $rules key => pipe-separated: required|email|int|min:8|in:a,b
     * @return array<string, list<string>> field => errors
     */
    public static function validate(array $data, array $rules): array
    {
        $errors = [];
        foreach ($rules as $field => $ruleStr) {
            $parts = array_map('trim', explode('|', $ruleStr));
            $value = $data[$field] ?? null;
            foreach ($parts as $rule) {
                if ($rule === 'required') {
                    if ($value === null || $value === '' || (is_array($value) && $value === [])) {
                        $errors[$field][] = "{$field} is required";
                        break;
                    }
                } elseif ($rule === 'email' && $value !== null && $value !== '') {
                    if (!is_string($value) || !filter_var($value, FILTER_VALIDATE_EMAIL)) {
                        $errors[$field][] = "{$field} must be a valid email";
                    }
                } elseif ($rule === 'int' && $value !== null && $value !== '') {
                    if (!is_numeric($value) || (int) $value != $value) {
                        $errors[$field][] = "{$field} must be an integer";
                    }
                } elseif (str_starts_with($rule, 'min:')) {
                    $min = (int) substr($rule, 4);
                    if (is_string($value) && strlen($value) < $min) {
                        $errors[$field][] = "{$field} must be at least {$min} characters";
                    }
                } elseif (str_starts_with($rule, 'in:')) {
                    $allowed = explode(',', substr($rule, 3));
                    if ($value !== null && !in_array((string) $value, $allowed, true)) {
                        $errors[$field][] = "{$field} must be one of: " . implode(', ', $allowed);
                    }
                }
            }
        }
        return $errors;
    }

    /**
     * @param array<string, list<string>> $errors
     */
    public static function failIfAny(array $errors): void
    {
        if ($errors === []) {
            return;
        }
        Response::error('Validation failed', 422, $errors);
    }
}
