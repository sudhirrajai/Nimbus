<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NimbusFixesTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->withoutMiddleware(\App\Http\Middleware\VerifyLicense::class);
    }

    private function superAdmin(): User
    {
        return User::factory()->create([
            'role' => 'root',
        ]);
    }

    public function test_node_status_returns_expanded_lts_versions(): void
    {
        $user = $this->superAdmin();

        $response = $this->actingAs($user)->getJson('/node/status');
        $response->assertStatus(200);

        $majors = collect($response->json('available_lts'))->pluck('major')->all();
        $this->assertEquals(['24', '22', '20', '18', '16', '14'], $majors);
    }

    public function test_node_install_validates_new_versions(): void
    {
        $user = $this->superAdmin();

        // Unsupported / invalid format should fail validation
        $bad = $this->actingAs($user)->postJson('/node/install', ['version' => 'invalid!@#']);
        $this->assertTrue(in_array($bad->status(), [422, 500]));
        $this->assertStringContainsString('format is invalid', json_encode($bad->json()));

        // Supported versions 14, 16, 24, 25 should pass validation
        foreach (['14', '16', '24', '25'] as $ver) {
            $lock = storage_path('logs/node_install.lock');
            @unlink($lock);
            $res = $this->actingAs($user)->postJson('/node/install', ['version' => $ver]);
            $this->assertStringNotContainsString('format is invalid', json_encode($res->json()), "Version {$ver} should pass validation");
            @unlink($lock);
        }
    }

    public function test_php_install_status_reads_status_file_and_clears_lock(): void
    {
        $user = $this->superAdmin();

        $lockFile = storage_path('logs/php_install.lock');
        $statusFile = storage_path('logs/php_install.status');
        $logFile = storage_path('logs/php_install.log');

        @unlink($lockFile);
        file_put_contents($statusFile, "completed\n");
        file_put_contents($logFile, "PHP 8.4 installation complete!\n");

        $res = $this->actingAs($user)->getJson('/php/versions/install-status');
        $res->assertStatus(200)
            ->assertJson([
                'status' => 'completed',
            ]);
        $this->assertFileDoesNotExist($statusFile);

        file_put_contents($statusFile, "failed\n");
        $resFail = $this->actingAs($user)->getJson('/php/versions/install-status');
        $resFail->assertStatus(200)
            ->assertJson([
                'status' => 'failed',
            ]);
    }

    public function test_file_manager_zip_rejects_invalid_zip_names(): void
    {
        $user = $this->superAdmin();

        $res = $this->actingAs($user)->postJson('/file-manager/projects/zip', [
            'path' => '',
            'items' => ['test.txt'],
            'zipName' => '..',
        ]);
        $res->assertStatus(422);
    }
}
