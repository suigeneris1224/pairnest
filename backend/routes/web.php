<?php

use App\Models\User;
use App\Services\AccountDeletion;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// Google Play requires a way to delete an account without the app.
Route::view('delete-account', 'delete-account')->name('delete-account');
Route::post('delete-account', function (Request $request) {
    $data = $request->validate([
        'recovery_key' => ['required', 'string', 'max:40'],
        'confirm' => ['accepted'],
    ], ['confirm.accepted' => 'Tick the box to confirm.']);
    $user = User::byRecoveryKey($data['recovery_key']);
    if (! $user) {
        return back()->withErrors(['recovery_key' => "That recovery key doesn't match any account."]);
    }
    AccountDeletion::delete($user);

    return view('delete-account', ['deleted' => true]);
})->middleware('throttle:auth-guess');
