package org.libra;

import java.awt.AlphaComposite;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.Base64;
import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.stream.MemoryCacheImageInputStream;
import javax.imageio.stream.MemoryCacheImageOutputStream;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

/** User photo only. Recognize, confine, and re-encode images before persistence. */
record ProfilePhoto(String mediaType, byte[] bytes) {
    private static final int MAX_BYTES = 1_048_576;
    private static final int MAX_AXIS = 2048;
    private static final int MAX_ENCODED = (MAX_BYTES+2)/3*4;
    private static final String PNG = "image/png", JPEG = "image/jpeg";
    private static final String PNG_PREFIX = "data:" + PNG + ";base64,";
    private static final String JPEG_PREFIX = "data:" + JPEG + ";base64,";

    static ProfilePhoto parse(Object value) {
        if (!(value instanceof String uri)) throw rejected("Photo must be a JPEG or PNG data URI.");
        boolean png=uri.startsWith(PNG_PREFIX);
        if (!png && !uri.startsWith(JPEG_PREFIX)) throw rejected("Choose a JPEG or PNG photo.");
        int start=png?PNG_PREFIX.length():JPEG_PREFIX.length();
        int length=uri.length()-start;
        if (length<4 || length>MAX_ENCODED || length%4!=0) throw rejected("Choose a valid photo no larger than 1 MiB.");
        byte[] raw;
        try { raw=Base64.getDecoder().decode(uri.substring(start)); }
        catch (IllegalArgumentException e) { throw rejected("Photo data is not valid base64."); }
        if (raw.length>MAX_BYTES) throw rejected("Photo must be no larger than 1 MiB.");
        if (!(png?isPng(raw):isJpeg(raw))) throw rejected("Photo must match its JPEG or PNG format.");
        String format=png?"PNG":"JPEG";
        try (var stream=new MemoryCacheImageInputStream(new ByteArrayInputStream(raw))) {
            var readers=ImageIO.getImageReadersByFormatName(format);
            if (!readers.hasNext()) throw new IllegalStateException("Required image decoder is unavailable.");
            var reader=readers.next();
            try {
                reader.setInput(stream,true,true);
                int width=reader.getWidth(0), height=reader.getHeight(0);
                if (width<1 || height<1 || width>MAX_AXIS || height>MAX_AXIS)
                    throw rejected("Photo width and height must be 1 to 2048 pixels.");
                // Draw pixels onto a fresh raster. Original metadata, transparency chunks,
                // extra frames, profiles, and trailing data are not copied.
                BufferedImage decoded=reader.read(0);
                BufferedImage canonical=new BufferedImage(width,height,png?BufferedImage.TYPE_INT_ARGB:BufferedImage.TYPE_INT_RGB);
                var painter=canonical.createGraphics();
                try { painter.setComposite(AlphaComposite.Src); painter.drawImage(decoded,0,0,null); }
                finally { painter.dispose(); }
                return new ProfilePhoto(png?PNG:JPEG,encode(canonical,format));
            } finally { reader.dispose(); }
        } catch (ResponseStatusException e) {
            throw e;
        } catch (IOException | RuntimeException e) {
            throw rejected("The photo is unreadable or exceeds 1 MiB after cleanup. Try a smaller image.");
        }
    }

    String dataUri() { return "data:"+mediaType+";base64,"+Base64.getEncoder().encodeToString(bytes); }

    private static byte[] encode(BufferedImage image,String format) throws IOException {
        var result=new ByteArrayOutputStream();
        OutputStream bounded=new OutputStream() {
            @Override public void write(int b) throws IOException {
                if (result.size()>=MAX_BYTES) throw new IOException("Photo is too large.");
                result.write(b);
            }
            @Override public void write(byte[] data,int offset,int length) throws IOException {
                if (length>MAX_BYTES-result.size()) throw new IOException("Photo is too large.");
                result.write(data,offset,length);
            }
        };
        var writers=ImageIO.getImageWritersByFormatName(format);
        if (!writers.hasNext()) throw new IOException("No image encoder.");
        var writer=writers.next();
        try (var stream=new MemoryCacheImageOutputStream(bounded)) {
            writer.setOutput(stream);
            writer.write(null,new IIOImage(image,null,null),writer.getDefaultWriteParam());
        } finally { writer.dispose(); }
        return result.toByteArray();
    }

    private static boolean isJpeg(byte[] raw) {
        int n=raw.length;
        return n>4 && (raw[0]&255)==255 && (raw[1]&255)==216 && (raw[2]&255)==255
                && (raw[n-2]&255)==255 && (raw[n-1]&255)==217;
    }
    private static boolean isPng(byte[] raw) {
        byte[] magic={(byte)137,80,78,71,13,10,26,10};
        byte[] ending={0,0,0,0,73,69,78,68,(byte)174,66,96,(byte)130};
        if (raw.length<45) return false;
        for (int i=0;i<magic.length;i++) if (raw[i]!=magic[i]) return false;
        for (int i=0;i<ending.length;i++) if (raw[raw.length-ending.length+i]!=ending[i]) return false;
        return true;
    }

    private static ResponseStatusException rejected(String error) {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST,error);
    }
}
