<?php

declare(strict_types=1);

namespace Plugins\MagixDailymotion\src;

use App\Backend\Controller\BaseController;
use Plugins\MagixDailymotion\db\DailymotionDb;
use Magepattern\Component\HTTP\Request;
use Magepattern\Component\Tool\SmartyTool;
use Magepattern\Component\Tool\FormTool;
use App\Component\Cache\CacheManager;
use App\Component\File\VideoUploadTool;

class BackendController extends BaseController
{
    public function run(): void
    {
        SmartyTool::addTemplateDir('dailymotion', ROOT_DIR . 'plugins' . DS . 'MagixDailymotion' . DS . 'views' . DS . 'admin');

        $action = $_GET['action'] ?? 'index';

        // 1. Interception des actions POST de configuration
        if ($action === 'saveConfig' && Request::isMethod('POST')) {
            $this->processSaveConfig();
            return;
        }

        if ($action === 'testConfig' && Request::isMethod('POST')) {
            $this->processTestConfig();
            return;
        }

        // 2. Routage dynamique pour les actions du widget
        if (method_exists($this, $action)) {
            $this->$action();
        } else {
            $this->index();
        }
    }

    /**
     * Traite la sauvegarde des identifiants Dailymotion.
     */
    private function processSaveConfig(): void
    {
        if (ob_get_length()) ob_clean();

        $token = $_POST['hashtoken'] ?? '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        $db = new DailymotionDb();

        // trim() uniquement pour ne pas altérer les caractères spéciaux des clés/mots de passe
        $data = [
            'apikey_dm'    => trim((string)($_POST['apikey_dm'] ?? '')),
            'apisecret_dm' => trim((string)($_POST['apisecret_dm'] ?? '')),
            'username_dm'  => trim((string)($_POST['username_dm'] ?? '')),
            'password_dm'  => trim((string)($_POST['password_dm'] ?? '')),
            'player_id_dm' => trim((string)($_POST['player_id_dm'] ?? ''))
        ];

        if ($db->saveAuthentication($data)) {
            CacheManager::clearFrontend('magixdailymotion');
            $this->jsonResponse(true, 'Configuration Dailymotion enregistrée avec succès.', ['type' => 'update']);
        } else {
            $this->jsonResponse(false, 'Erreur lors de la sauvegarde de la configuration.');
        }
    }

    /**
     * Teste les identifiants Dailymotion et les droits d'upload sans envoyer de vidéo.
     */
    private function processTestConfig(): void
    {
        if (ob_get_length()) ob_clean();

        $token = $_POST['hashtoken'] ?? '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        // On teste en priorité les champs saisis dans le formulaire (sinon fallback BDD)
        $postedAuth = [
            'apikey_dm'    => trim((string)($_POST['apikey_dm'] ?? '')),
            'apisecret_dm' => trim((string)($_POST['apisecret_dm'] ?? '')),
            'username_dm'  => trim((string)($_POST['username_dm'] ?? '')),
            'password_dm'  => trim((string)($_POST['password_dm'] ?? ''))
        ];

        $hasPostedValues = !empty($postedAuth['apikey_dm']) && !empty($postedAuth['apisecret_dm']);

        try {
            $api = $this->initDailymotionApi(
                ['read', 'write', 'manage_videos'],
                $hasPostedValues ? $postedAuth : null,
                true // Force un nouveau token (vide la session SDK précédente)
            );

            // 1. Vérification du compte connecté
            $me = $api->get('/me', ['fields' => ['id', 'username', 'screenname']]);

            // 2. Vérification du droit d'upload (sans transférer de fichier)
            $uploadCheck = $api->get('/file/upload');
            $canUpload = !empty($uploadCheck['upload_url']);

            $accountName = $me['screenname'] ?? $me['username'] ?? 'Inconnu';
            $accountId   = $me['id'] ?? '?';

            if (ob_get_length()) ob_clean();

            if ($canUpload) {
                $this->jsonResponse(
                    true,
                    "Connexion réussie ! Compte : {$accountName} (ID : {$accountId}) — Droit d'upload validé."
                );
            } else {
                $this->jsonResponse(
                    false,
                    "Compte authentifié ({$accountName}), mais impossible d'obtenir une URL d'upload."
                );
            }
        } catch (\Throwable $e) {
            if (ob_get_length()) ob_clean();

            $errorMsg = $e->getMessage();
            if (stripos($errorMsg, 'client_secret') !== false || stripos($errorMsg, 'invalid_client') !== false) {
                $errorMsg .= ' (Vérifiez que vous utilisez bien une Clé API Publique pour le mode mot de passe sur api.dailymotion.com, sans espace superflu.)';
            }

            $this->jsonResponse(false, 'Échec du test API : ' . $errorMsg);
        }
    }

    /**
     * Charge le SDK Dailymotion via son autoloader Composer (ou fichier direct)
     * et retourne une instance authentifiée.
     */
    private function initDailymotionApi(array $scopes, ?array $customAuth = null, bool $forceFreshToken = false): \Dailymotion
    {
        if (!class_exists(\Dailymotion::class)) {
            $sdkDir = ROOT_DIR . 'plugins' . DS . 'MagixDailymotion' . DS . 'dailymotion-sdk-php-master';
            $autoloadPath = $sdkDir . DS . 'vendor' . DS . 'autoload.php';
            $classPath = $sdkDir . DS . 'Dailymotion.php';

            if (file_exists($autoloadPath)) {
                require_once $autoloadPath;
            }

            if (!class_exists(\Dailymotion::class) && file_exists($classPath)) {
                require_once $classPath;
            }

            if (!class_exists(\Dailymotion::class)) {
                throw new \RuntimeException('SDK Dailymotion introuvable dans : ' . $sdkDir);
            }
        }

        if ($customAuth !== null) {
            $auth = $customAuth;
        } else {
            $db = new DailymotionDb();
            $auth = $db->getAuthentication();
        }

        if (!$auth || empty($auth['apikey_dm']) || empty($auth['apisecret_dm'])) {
            throw new \RuntimeException('Clés d\'authentification Dailymotion manquantes dans la configuration du plugin.');
        }

        $api = new \Dailymotion();

        // Évite de réutiliser un ancien token mis en cache par le SDK lors d'un test
        if ($forceFreshToken) {
            $api->logout();
        }

        $api->setGrantType(
            \Dailymotion::GRANT_TYPE_PASSWORD,
            $auth['apikey_dm'],
            $auth['apisecret_dm'],
            $scopes,
            [
                'username' => $auth['username_dm'] ?? '',
                'password' => $auth['password_dm'] ?? ''
            ]
        );

        return $api;
    }

    /**
     * Affiche la page de configuration principale du plugin.
     */
    private function index(): void
    {
        $db = new DailymotionDb();
        $config = $db->getAuthentication();

        $this->view->assign([
            'dm_config' => $config,
            'hashtoken' => $this->session->getToken()
        ]);

        $this->view->display('index.tpl');
    }

    // ==========================================
    // MÉTHODES DU WIDGET (AJAX)
    // ==========================================

    public function loadList(): void
    {
        if (ob_get_length()) ob_clean();

        $itemType = $_GET['module'] ?? '';
        $itemId = (int)($_GET['id_module'] ?? 0);

        if (empty($itemType) || $itemId === 0) {
            echo '<div class="alert alert-warning">Paramètres manquants.</div>';
            return;
        }

        $db = new DailymotionDb();
        $videos = $db->fetchVideosByItem($itemType, $itemId);

        $columns = [
            'thumbnail_360_url' => ['title' => 'Aperçu', 'type' => 'image', 'class' => 'img-thumbnail', 'width' => '120px'],
            'name_pdn'          => ['title' => 'Nom', 'type' => 'text', 'class' => 'fw-bold text-dark'],
            'visibility_pdm'    => ['title' => 'Visibilité', 'type' => 'status', 'class' => 'text-center']
        ];

        $config = $db->getAuthentication();

        $this->view->assign([
            'videos'       => $videos,
            'ajax_columns' => $columns,
            'item_type'    => $itemType,
            'item_id'      => $itemId,
            'player_id'    => $config['player_id_dm'] ?? '',
            'hashtoken'    => $this->session->getToken()
        ]);

        $this->view->display('ajax/manager.tpl');
    }

    public function upload(): void
    {
        if (ob_get_length()) ob_clean();

        $token = Request::isPost('hashtoken') ? $_POST['hashtoken'] : '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        $itemType    = FormTool::simpleClean($_POST['module_dm'] ?? '');
        $itemId      = (int)($_POST['id_module'] ?? 0);
        $visibility  = FormTool::simpleClean($_POST['video_visibility'] ?? 'private');
        $customTitle = FormTool::simpleClean($_POST['video_title'] ?? '');

        if (empty($itemType) || $itemId === 0) {
            $this->jsonResponse(false, 'Les références du module sont obligatoires.');
        }

        $uploadTool = new VideoUploadTool();
        $uploadResult = $uploadTool->singleVideoUpload('upload', ['video', $itemType, (string)$itemId]);

        if (!$uploadResult['status']) {
            $this->jsonResponse(false, $uploadResult['msg']);
        }

        // Définition du titre final
        $finalTitle = !empty($customTitle) ? $customTitle : pathinfo($_FILES['file']['name'], PATHINFO_FILENAME);
        if (empty($customTitle)) {
            $finalTitle = ucwords(str_replace(['_', '-'], ' ', $finalTitle));
        }

        try {
            $apiData = $this->pushToDailymotionAPI($uploadResult['full_path'], $finalTitle, $visibility);

            $uploadTool->removeLocalVideo($uploadResult['full_path']);

            $db = new DailymotionDb();
            $db->insertVideo([
                'item_type'         => $itemType,
                'item_id'           => $itemId,
                'name_pdn'          => $finalTitle,
                'video_id_pdn'      => $apiData['id'],
                'private_id'        => $apiData['private_id'] ?? null,
                'visibility_pdm'    => $visibility,
                'thumbnail_360_url' => $apiData['thumbnail_360_url'] ?? null,
                'thumbnail_720_url' => $apiData['thumbnail_720_url'] ?? null,
            ]);

            CacheManager::clearFrontend('magixdailymotion');

            if (ob_get_length()) ob_clean();
            $this->jsonResponse(true, 'Vidéo transférée et liée avec succès.');
        } catch (\Throwable $e) {
            $uploadTool->removeLocalVideo($uploadResult['full_path']);
            if (ob_get_length()) ob_clean();
            $this->jsonResponse(false, 'Erreur API : ' . $e->getMessage());
        }
    }

    private function pushToDailymotionAPI(string $filePath, string $title, string $visibility): array
    {
        $api = $this->initDailymotionApi(['write', 'manage_videos']);

        $urlUpload = $api->uploadFile($filePath);

        $videoData = [
            'url'                 => $urlUpload,
            'title'               => $title,
            'published'           => ($visibility !== 'draft'),
            'private'             => ($visibility === 'private'),
            'is_created_for_kids' => false
        ];

        $result = $api->post('/me/videos', $videoData);
        $details = $api->get('/video/' . $result['id'], [
            'fields' => ['private_id', 'thumbnail_360_url', 'thumbnail_720_url']
        ]);

        return array_merge($result, $details);
    }


    public function delete(): void
    {
        if (ob_get_length()) ob_clean();

        $token = Request::isPost('hashtoken') ? $_POST['hashtoken'] : '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        $idVideo = (int)($_POST['id_dm_item'] ?? 0);

        if ($idVideo > 0) {
            $db = new DailymotionDb();
            $video = $db->getVideoById($idVideo);

            if ($video && !empty($video['video_id_pdn'])) {
                try {
                    $api = $this->initDailymotionApi(['delete', 'manage_videos']);
                    $api->delete('/video/' . $video['video_id_pdn']);
                } catch (\Throwable $e) {
                    // On poursuit la suppression en BDD même si la vidéo est déjà absente sur Dailymotion
                }
            }

            if ($db->deleteVideo($idVideo)) {
                CacheManager::clearFrontend('magixdailymotion');
                if (ob_get_length()) ob_clean();
                $this->jsonResponse(true, 'Vidéo supprimée avec succès.');
            }
        }
        $this->jsonResponse(false, 'Impossible de supprimer cette vidéo.');
    }

    public function reorder(): void
    {
        if (ob_get_length()) ob_clean();

        $token = Request::isPost('hashtoken') ? $_POST['hashtoken'] : '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        $orderedIds = $_POST['ids'] ?? [];

        if (!empty($orderedIds) && is_array($orderedIds)) {
            $db = new DailymotionDb();
            if ($db->reorderVideo($orderedIds)) {
                CacheManager::clearFrontend('magixdailymotion');
                $this->jsonResponse(true, 'Ordre mis à jour.');
            }
        }
        $this->jsonResponse(false, 'Erreur lors du tri.');
    }
    /**
     * Re-synchronise les miniatures et le private_id auprès de Dailymotion
     * une fois l'encodage terminé.
     */
    public function syncVideos(): void
    {
        if (ob_get_length()) ob_clean();

        $token = Request::isPost('hashtoken') ? $_POST['hashtoken'] : '';
        if (!$this->session->validateToken($token)) {
            $this->jsonResponse(false, 'Session expirée.');
        }

        $itemType = FormTool::simpleClean($_POST['module_dm'] ?? '');
        $itemId   = (int)($_POST['id_module'] ?? 0);

        if (empty($itemType) || $itemId === 0) {
            $this->jsonResponse(false, 'Les références du module sont obligatoires.');
        }

        $db = new DailymotionDb();
        $videos = $db->fetchVideosByItem($itemType, $itemId);

        if (empty($videos)) {
            $this->jsonResponse(false, 'Aucune vidéo à synchroniser.');
        }

        try {
            $api = $this->initDailymotionApi(['read', 'manage_videos']);
            $updated = 0;
            $encoding = 0;

            foreach ($videos as $video) {
                if (empty($video['video_id_pdn'])) {
                    continue;
                }

                $details = $api->get('/video/' . $video['video_id_pdn'], [
                    'fields' => ['status', 'private_id', 'thumbnail_360_url', 'thumbnail_720_url']
                ]);

                $status = (string)($details['status'] ?? '');
                if ($status !== '' && !in_array($status, ['published', 'ready'], true)) {
                    $encoding++;
                }

                $db->updateVideoMeta((int)$video['id_dm_item'], [
                    'private_id'        => !empty($details['private_id']) ? $details['private_id'] : $video['private_id'],
                    'thumbnail_360_url' => !empty($details['thumbnail_360_url']) ? $details['thumbnail_360_url'] : $video['thumbnail_360_url'],
                    'thumbnail_720_url' => !empty($details['thumbnail_720_url']) ? $details['thumbnail_720_url'] : $video['thumbnail_720_url'],
                ]);

                $updated++;
            }

            CacheManager::clearFrontend('magixdailymotion');

            $msg = "{$updated} vidéo(s) synchronisée(s).";
            if ($encoding > 0) {
                $msg .= " ({$encoding} encore en cours d'encodage sur Dailymotion.)";
            }

            if (ob_get_length()) ob_clean();
            $this->jsonResponse(true, $msg);
        } catch (\Throwable $e) {
            if (ob_get_length()) ob_clean();
            $this->jsonResponse(false, 'Erreur de synchronisation : ' . $e->getMessage());
        }
    }
}
?>