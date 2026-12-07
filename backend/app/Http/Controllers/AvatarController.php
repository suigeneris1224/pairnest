<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\Photo;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\Response;

/**
 * Profile photos, kept private: only the person and their partner can fetch
 * them. Uploads are squared to 512px and re-encoded, which drops EXIF data
 * such as GPS location.
 */
class AvatarController extends Controller
{
    private const SIZE = 512;

    private const DIR = 'avatars';

    public function store(Request $request): JsonResponse
    {
        $request->validate(['photo' => Photo::RULES]);
        $jpeg = Photo::jpeg($request->file('photo'), self::SIZE, self::SIZE);
        $path = self::DIR.'/'.Str::random(40).'.jpg';
        Storage::disk('local')->put($path, $jpeg);

        $user = $request->user();
        $old = $user->avatar_path;
        $user->forceFill(['avatar_path' => $path, 'avatar_updated_at' => now()])->save();
        if ($old) {
            Storage::disk('local')->delete($old);
        }

        return response()->json(['user' => $user->load('couple.members')]);
    }

    public function destroy(Request $request): JsonResponse
    {
        $user = $request->user();
        if ($user->avatar_path) {
            Storage::disk('local')->delete($user->avatar_path);
        }
        $user->forceFill(['avatar_path' => null, 'avatar_updated_at' => null])->save();

        return response()->json(['user' => $user->load('couple.members')]);
    }

    /** Your own photo, or your partner's; anyone else gets a 404. */
    public function show(Request $request, int $id): Response
    {
        $me = $request->user();
        $member = $id === $me->id ? $me : User::where('id', $id)->whereNotNull('couple_id')->where('couple_id', $me->couple_id)->first();
        if (! $member || ! $member->avatar_path || ! Storage::disk('local')->exists($member->avatar_path)) {
            abort(404);
        }

        return response(Storage::disk('local')->get($member->avatar_path), 200, [
            'Content-Type' => 'image/jpeg',
            'Cache-Control' => 'private, max-age=86400',
        ]);
    }
}
