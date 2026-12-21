<?php
/**
 * Run JED Checker (com_jedchecker 3.x) against a package zip from the command
 * line, without the administrator UI. Development helper, not part of the
 * plugin package.
 *
 * Needs a Joomla 5/6 site with com_jedchecker installed. In the official
 * Joomla Docker image, for example:
 *
 *   docker compose cp tools/jedcheck.php web:/tmp/jedcheck.php
 *   docker compose cp dist/plg_system_hqoidc-x.y.z.zip web:/tmp/
 *   docker compose exec -u www-data web php /tmp/jedcheck.php /tmp/plg_system_hqoidc-x.y.z.zip
 *
 * Prints one line per rule with its counts, followed by every finding that is
 * not "passed" or "info". Exit code 1 when any rule reports an error.
 *
 * @package     plg_system_hqoidc
 * @copyright   (C) 2026 byHQ AB
 * @license     GPL-2.0-or-later
 */

const _JEXEC = 1;

$root = getenv('JOOMLA_ROOT') ?: '/var/www/html';
define('JPATH_BASE', $root);
require_once JPATH_BASE . '/includes/defines.php';
require_once JPATH_BASE . '/includes/framework.php';

use Joomla\CMS\Factory;
use Joomla\CMS\Language\Text;
use Joomla\Component\Jedchecker\Administrator\Api\CheckerApi;

if ($argc < 2) {
    fwrite(STDERR, "Usage: php jedcheck.php <package.zip>\n");
    exit(2);
}

// Same container setup as cli/joomla.php.
$container = Factory::getContainer();
$container->alias('session', 'session.cli')
    ->alias('JSession', 'session.cli')
    ->alias(\Joomla\CMS\Session\Session::class, 'session.cli')
    ->alias(\Joomla\Session\Session::class, 'session.cli')
    ->alias(\Joomla\Session\SessionInterface::class, 'session.cli');
Factory::$application = $container->get(\Joomla\Console\Application::class);

$lang = Factory::getLanguage();
$lang->load('com_jedchecker', JPATH_ADMINISTRATOR, 'en-GB', true);
$lang->load('com_jedchecker', JPATH_ADMINISTRATOR . '/components/com_jedchecker', 'en-GB', true);

\JLoader::registerNamespace(
    'Joomla\\Component\\Jedchecker\\Administrator',
    JPATH_ADMINISTRATOR . '/components/com_jedchecker/src'
);

$result = CheckerApi::check($argv[1], JPATH_ROOT . '/tmp');

if (!$result['success']) {
    fwrite(STDERR, 'JED Checker failed: ' . $result['error'] . "\n");
    exit(2);
}

$errors = 0;

foreach ($result['rules'] as $rule) {
    $c = $rule['data']['count'];
    $errors += $c['error'];

    printf(
        "%-10s E%d W%d C%d N%d I%d P%d  %s%s\n",
        $rule['id'],
        $c['error'],
        $c['warning'],
        $c['compatibility'],
        $c['notice'],
        $c['info'],
        $c['passed'],
        Text::_($rule['title']),
        $rule['error'] !== '' ? '  RULE FAILED: ' . $rule['error'] : ''
    );

    foreach ($rule['data']['issues'] as $issue) {
        if (\in_array($issue['type'], ['passed', 'info'], true)) {
            continue;
        }

        printf(
            "    %-13s %s%s  %s%s\n",
            $issue['type'],
            $issue['location'],
            $issue['line'] ? ':' . $issue['line'] : '',
            trim(strip_tags(str_replace('<br />', '; ', $issue['text']))),
            $issue['code'] ? '  | ' . trim($issue['code']) : ''
        );
    }
}

exit($errors > 0 ? 1 : 0);
