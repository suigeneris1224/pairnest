<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Delete your Pairnest account</title>
    <style>
        body { margin: 0; font-family: system-ui, -apple-system, "Segoe UI", sans-serif; background: #f6f3ec; color: #2f3a33; line-height: 1.5; }
        main { max-width: 34rem; margin: 0 auto; padding: 2.5rem 1.25rem 4rem; }
        h1 { font-size: 1.6rem; margin: 0 0 .75rem; }
        .card { background: #fff; border-radius: 1.25rem; padding: 1.5rem; margin-top: 1.25rem; box-shadow: 0 1px 3px rgba(0,0,0,.06); }
        ul { padding-left: 1.2rem; }
        label { display: block; font-weight: 600; margin: 1rem 0 .4rem; }
        input[type=text] { box-sizing: border-box; width: 100%; padding: .75rem .9rem; font: 1.05rem ui-monospace, monospace; letter-spacing: .05em; border: 1px solid #cfd6cf; border-radius: .75rem; text-transform: uppercase; }
        .check { display: flex; gap: .6rem; align-items: flex-start; font-weight: 400; }
        .check input { margin-top: .3rem; }
        button { margin-top: 1.25rem; width: 100%; padding: .85rem; font-size: 1rem; font-weight: 600; color: #fff; background: #b3412e; border: 0; border-radius: 999px; cursor: pointer; }
        .error { color: #b3412e; font-size: .92rem; margin: .35rem 0 0; }
        .muted { color: #6b746d; font-size: .92rem; }
    </style>
</head>
<body>
<main>
    @if (!empty($deleted))
        <h1>Your account is deleted</h1>
        <p>Your Pairnest account and personal data have been erased. Any phone still signed in to it has been signed out.</p>
        <p class="muted">You can close this page.</p>
    @else
        <h1>Delete your Pairnest account</h1>
        <p>You can also do this in the app: <strong>Us → Settings → Delete account</strong>.</p>

        <div class="card">
            <strong>What's deleted</strong>
            <ul>
                <li>Your name, photo, onboarding answers and recovery key</li>
                <li>Your feelings check-ins, Money Talk answers, paydays and personal wallets</li>
                <li>Every phone signed in to your account</li>
            </ul>
            <strong>What your partner keeps</strong>
            <p>Shared expenses, goals, bills and settle-ups stay in your partner's nest so their totals still add up. They show as made by "Former partner", not your name. If you're the only one left in your nest, the whole nest is deleted.</p>
            <p class="muted">This can't be undone.</p>
        </div>

        <form class="card" method="post" action="{{ route('delete-account') }}">
            @csrf
            <label for="recovery_key">Your recovery key</label>
            <input id="recovery_key" name="recovery_key" type="text" autocomplete="off" placeholder="XXXX-XXXX-XXXX-XXXX" value="{{ old('recovery_key') }}" required>
            @error('recovery_key')<p class="error">{{ $message }}</p>@enderror
            <p class="muted">Lost it? Open Pairnest on a signed-in phone and make a new one in Settings, or delete your account there.</p>

            <label class="check"><input type="checkbox" name="confirm" value="1" required> I understand my account will be deleted for good.</label>
            @error('confirm')<p class="error">{{ $message }}</p>@enderror

            <button type="submit">Delete my account</button>
        </form>
    @endif
</main>
</body>
</html>
