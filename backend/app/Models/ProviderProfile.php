<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUlids;
use Illuminate\Database\Eloquent\Model;

/**
 * Administrator-managed server settings. Users never supply hostnames (anti-SSRF).
 *
 * @property string $id
 * @property string $key
 * @property string $label
 * @property string $driver
 * @property string|null $imap_host
 * @property int|null $imap_port
 * @property string|null $imap_encryption
 * @property string|null $smtp_host
 * @property int|null $smtp_port
 * @property string|null $smtp_encryption
 * @property bool $saves_sent_automatically
 * @property int $max_connections_per_mailbox
 * @property list<string> $domains
 * @property bool $enabled
 */
class ProviderProfile extends Model
{
    use HasUlids;

    public const DRIVER_IMAP_SMTP = 'imap_smtp';

    public const DRIVER_GMAIL = 'gmail';

    /** Personal Gmail over IMAP/SMTP with a Google App Password (no OAuth review needed). */
    public const KEY_GMAIL_APP_PASSWORD = 'gmail_app_password';

    protected $guarded = ['*'];

    protected function casts(): array
    {
        return [
            'domains' => 'array',
            'saves_sent_automatically' => 'boolean',
            'enabled' => 'boolean',
            'imap_port' => 'integer',
            'smtp_port' => 'integer',
            'max_connections_per_mailbox' => 'integer',
        ];
    }

    /**
     * Personal mail domains that may be linked as an extra mailbox, never used to sign in.
     * Disabling the profile in the admin panel withdraws them.
     *
     * @return list<string>
     */
    public static function personalDomains(): array
    {
        $profile = self::query()
            ->where('key', self::KEY_GMAIL_APP_PASSWORD)
            ->where('driver', self::DRIVER_IMAP_SMTP)
            ->where('enabled', true)
            ->first();

        return $profile === null ? [] : array_values(array_map('strtolower', $profile->domains));
    }

    public static function forEmailDomain(string $email): ?self
    {
        $domain = strtolower(substr(strrchr($email, '@') ?: '', 1));

        return self::query()
            ->where('driver', self::DRIVER_IMAP_SMTP)
            ->where('enabled', true)
            ->get()
            ->first(fn (self $p) => in_array($domain, array_map('strtolower', $p->domains), true));
    }
}
