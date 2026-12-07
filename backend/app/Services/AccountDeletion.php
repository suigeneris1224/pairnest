<?php

namespace App\Services;

use App\Models\ConversationAnswer;
use App\Models\Couple;
use App\Models\MoodCheckin;
use App\Models\Payday;
use App\Models\User;
use App\Models\Wallet;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * Deletes an account, as the App Store and Google Play require.
 *
 * With a partner still in the nest, the account is erased but its row stays
 * as an anonymous "Former partner", so the shared expenses, goal savings and
 * settle-ups the partner relies on still add up. Everything personal goes:
 * name, onboarding answers, photo, recovery key, phones, feelings, Money Talk
 * answers, paydays and personal wallets.
 *
 * The last person in a nest (or someone never paired) takes the whole nest
 * with them.
 */
class AccountDeletion
{
    public const FORMER_NAME = 'Former partner';

    public static function delete(User $user): void
    {
        $couple = $user->couple;
        $othersRemain = $couple && $couple->members()->whereKeyNot($user->id)->whereNull('deleted_at')->exists();

        $othersRemain ? static::anonymise($user) : static::erase($user, $couple);
    }

    private static function anonymise(User $user): void
    {
        $avatar = $user->avatar_path;
        DB::transaction(function () use ($user) {
            MoodCheckin::where('user_id', $user->id)->delete();
            ConversationAnswer::where('user_id', $user->id)->delete();
            Payday::where('user_id', $user->id)->delete();
            // Entries on these wallets stay, without a wallet.
            Wallet::where('user_id', $user->id)->delete();
            $user->tokens()->delete();
            $user->forceFill([
                'name' => self::FORMER_NAME,
                'email' => null,
                'password' => null,
                'remember_token' => null,
                'recovery_key_hash' => null,
                'profile' => null,
                'avatar_path' => null,
                'avatar_updated_at' => null,
                'deleted_at' => now(),
            ])->save();
        });
        if ($avatar) {
            Storage::disk('local')->delete($avatar);
        }
    }

    private static function erase(User $user, ?Couple $couple): void
    {
        $people = $couple ? $couple->members()->get() : collect([$user]);
        $files = $people->pluck('avatar_path')
            ->merge($couple ? $couple->goals()->pluck('photo_path') : [])
            ->filter()->all();

        DB::transaction(function () use ($people, $couple) {
            $ids = $people->pluck('id');
            PersonalAccessToken::where('tokenable_type', User::class)->whereIn('tokenable_id', $ids)->delete();
            // The nest's tables cascade from the couple; what's left hangs off the users.
            $couple?->delete();
            User::whereIn('id', $ids)->delete();
        });
        Storage::disk('local')->delete($files);
    }
}
