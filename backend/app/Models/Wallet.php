<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class Wallet extends Model
{
    public const KINDS = ['cash', 'ewallet', 'debit', 'credit', 'bank'];

    /** Local banks, e-wallets and pay-later apps; the app styles each card by its provider. */
    public const PROVIDERS = [
        'gcash', 'maya', 'grabpay', 'shopeepay', 'coins', 'palawanpay', 'lazadawallet', 'diskartech',
        'maribank', 'gotyme', 'tonik', 'uno', 'cimb', 'uniondigital', 'ofbank', 'mayabank', 'komo',
        'atome', 'billease', 'homecredit', 'ggives', 'spaylater', 'sloan', 'lazpaylater', 'tiktokpaylater',
        'bpi', 'bdo', 'metrobank', 'unionbank', 'securitybank', 'landbank', 'pnb', 'rcbc', 'chinabank', 'eastwest', 'psbank', 'aub',
        'maybank', 'hsbc', 'dbp', 'bankcom', 'sterling', 'pbcom', 'bdonetwork',
        'cash', 'other',
    ];

    /** Old provider keys still sent by older app builds, and what they are now. */
    public const RENAMED_PROVIDERS = ['seabank' => 'maribank'];

    protected $fillable = ['user_id', 'name', 'kind', 'provider', 'last4', 'opening_balance', 'show_balance_to_partner', 'builtin', 'archived_at'];

    protected $hidden = ['opening_balance', 'couple_id'];

    protected function casts(): array
    {
        return [
            'opening_balance' => 'float',
            'show_balance_to_partner' => 'boolean',
            'builtin' => 'boolean',
            'archived_at' => 'datetime',
        ];
    }

    public function isShared(): bool
    {
        return $this->user_id === null;
    }

    /** Shared wallets and your own; never your partner's personal ones. */
    public function usableBy(int $userId): bool
    {
        return $this->user_id === null || $this->user_id === $userId;
    }

    /** The payment_method tag older clients and reports read. */
    public function paymentMethod(): string
    {
        return match (true) {
            in_array($this->provider, ['gcash', 'maya'], true) => $this->provider,
            $this->kind === 'cash' => 'cash',
            in_array($this->kind, ['debit', 'credit'], true) => 'card',
            default => 'bank',
        };
    }

    /**
     * Money in minus money out, per wallet id, from every transaction:
     * income and releases land in a wallet; expenses and goal transfers leave
     * it; a move leaves one wallet and lands in another, and so does paying
     * a partner back when the settle-up names wallets.
     *
     * @return array<int, float>
     */
    public static function flows(int $coupleId): array
    {
        $out = DB::table('transactions')
            ->where('couple_id', $coupleId)->whereNotNull('wallet_id')
            ->groupBy('wallet_id')
            ->selectRaw("wallet_id as id, sum(case when type in ('income', 'release') then amount else -amount end) as net")
            ->pluck('net', 'id');
        $in = DB::table('transactions')
            ->where('couple_id', $coupleId)->where('type', 'move')->whereNotNull('to_wallet_id')
            ->groupBy('to_wallet_id')
            ->selectRaw('to_wallet_id as id, sum(amount) as net')
            ->pluck('net', 'id');

        $settledOut = DB::table('settlements')
            ->where('couple_id', $coupleId)->whereNotNull('from_wallet_id')
            ->groupBy('from_wallet_id')
            ->selectRaw('from_wallet_id as id, -sum(amount) as net')
            ->pluck('net', 'id');
        $settledIn = DB::table('settlements')
            ->where('couple_id', $coupleId)->whereNotNull('to_wallet_id')
            ->groupBy('to_wallet_id')
            ->selectRaw('to_wallet_id as id, sum(amount) as net')
            ->pluck('net', 'id');

        $flows = [];
        foreach ([$out, $in, $settledOut, $settledIn] as $rows) {
            foreach ($rows as $id => $net) {
                $flows[$id] = round(($flows[$id] ?? 0) + (float) $net, 2);
            }
        }

        return $flows;
    }

    /** What the viewer may see of this wallet, with its balance or null when private. */
    public function presentFor(int $viewerId, array $flows): array
    {
        $visible = $this->usableBy($viewerId) || $this->show_balance_to_partner;

        return $this->toArray() + [
            'is_shared' => $this->isShared(),
            'balance' => $visible ? round($this->opening_balance + ($flows[$this->id] ?? 0), 2) : null,
        ];
    }

    /**
     * The active wallet $id in $couple that $userId may use (shared or their own),
     * or a validation error on $field.
     */
    public static function usable(Couple $couple, int $id, int $userId, string $field = 'wallet_id'): self
    {
        $wallet = $couple->wallets()->active()->find($id);
        if (! $wallet || ! $wallet->usableBy($userId)) {
            throw ValidationException::withMessages([$field => 'Pick one of your wallets or a shared one.']);
        }

        return $wallet;
    }

    /**
     * Refuses when any of $ids is a partner's personal wallet: only its owner
     * changes what goes in or out of it, even when logging for the other.
     */
    public static function ensureNotPartners(Couple $couple, int $actorId, ?int ...$ids): void
    {
        $owner = $couple->wallets()
            ->whereIn('id', array_filter($ids))
            ->whereNotNull('user_id')->where('user_id', '!=', $actorId)
            ->with('user:id,name')->first()?->user;
        if ($owner) {
            abort(403, "Only {$owner->name} can change entries on their own wallets.");
        }
    }

    /**
     * The wallet to log with: $id when $userId may still use it, else null.
     * For remembered links (a bill's or payday's wallet) that may have been
     * archived since, or belong to the other partner.
     */
    public static function quietly(Couple $couple, ?int $id, int $userId): ?self
    {
        if ($id === null) {
            return null;
        }
        $wallet = $couple->wallets()->active()->find($id);

        return $wallet && $wallet->usableBy($userId) ? $wallet : null;
    }

    /** Gives $user their built-in Cash wallet in $couple, unless they have one. */
    public static function ensureCash(Couple $couple, User $user): void
    {
        $couple->wallets()->firstOrCreate(
            ['user_id' => $user->id, 'builtin' => true],
            ['name' => 'Cash', 'kind' => 'cash', 'provider' => 'cash', 'opening_balance' => 0],
        );
    }

    public function scopeActive(Builder $query): void
    {
        $query->whereNull('archived_at');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
