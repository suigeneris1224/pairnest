<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Validation\ValidationException;

/**
 * Turns an uploaded photo into an upright, centre-cropped JPEG of a fixed
 * size. Re-encoding drops EXIF data such as GPS location.
 */
class Photo
{
    /** Pixel limits too: a small file can still decode into a huge image. */
    public const RULES = ['required', 'image', 'mimes:jpeg,png,webp', 'max:8192', 'dimensions:max_width=6000,max_height=6000'];

    public static function jpeg(UploadedFile $file, int $width, int $height): string
    {
        $path = $file->getRealPath();
        $mime = $file->getMimeType();
        $image = match ($mime) {
            'image/png' => @imagecreatefrompng($path),
            'image/webp' => @imagecreatefromwebp($path),
            default => @imagecreatefromjpeg($path),
        };
        if (! $image) {
            throw ValidationException::withMessages(['photo' => "That photo couldn't be read. Try another one."]);
        }

        // Phones store rotation in EXIF; apply it before the metadata is dropped.
        if ($mime === 'image/jpeg' && function_exists('exif_read_data')) {
            $orientation = (int) (@exif_read_data($path)['Orientation'] ?? 1);
            $image = match ($orientation) {
                3 => imagerotate($image, 180, 0),
                6 => imagerotate($image, -90, 0),
                8 => imagerotate($image, 90, 0),
                default => $image,
            };
        }

        // The largest centred crop with the target's shape.
        $w = imagesx($image);
        $h = imagesy($image);
        $scale = min($w / $width, $h / $height);
        $cw = (int) round($width * $scale);
        $ch = (int) round($height * $scale);
        $out = imagecreatetruecolor($width, $height);
        // White behind transparent PNGs instead of black.
        imagefill($out, 0, 0, imagecolorallocate($out, 255, 255, 255));
        imagecopyresampled($out, $image, 0, 0, intdiv($w - $cw, 2), intdiv($h - $ch, 2), $width, $height, $cw, $ch);

        ob_start();
        imagejpeg($out, null, 85);

        return (string) ob_get_clean();
    }
}
