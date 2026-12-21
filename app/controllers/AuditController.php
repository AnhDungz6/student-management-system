<?php
require_once APP_ROOT . '/app/services/ReportService.php';

class AuditController
{
    public function index()
    {
        $reportService = new ReportService();
        $tableFilter   = trim($_GET['table'] ?? '');
        $keyword       = trim($_GET['keyword'] ?? '');
        $auditLogs     = $reportService->getAuditLogs(100, $tableFilter, $keyword);

        include APP_ROOT . '/app/views/audit/index.php';
    }
}
