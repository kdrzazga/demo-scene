class FigureFinisher {
    constructor(textures) {
        this.textures = textures;
        this.outlineColor = '#0b0705';
        this.outlineWidth = 3;
        this.solidAlpha = 200;
        this.lightColor = 'rgba(255, 214, 150, 0.30)';
        this.shadeColor = 'rgba(18, 8, 34, 0.46)';
    }

    finish(rawKey, key, width, height) {
        const drawing = this.textures.get(rawKey).getSourceImage();
        const finished = this.textures.createCanvas(key, width, height);
        const context = finished.getContext();
        const outline = this.tinted(this.solidPartOf(drawing, width, height), width, height, brush => {
            brush.globalCompositeOperation = 'source-in';
            brush.fillStyle = this.outlineColor;
        });
        for (let step = 0; step < 8; step++) {
            const angle = step * Math.PI / 4;
            context.drawImage(outline, Math.cos(angle) * this.outlineWidth, Math.sin(angle) * this.outlineWidth);
        }
        context.drawImage(this.tinted(drawing, width, height, brush => {
            brush.globalCompositeOperation = 'source-atop';
            brush.fillStyle = this.createShading(brush, width, height);
        }), 0, 0);
        finished.refresh();
        this.textures.remove(rawKey);
    }

    solidPartOf(drawing, width, height) {
        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        const brush = canvas.getContext('2d');
        brush.drawImage(drawing, 0, 0);
        const pixels = brush.getImageData(0, 0, width, height);
        for (let alpha = 3; alpha < pixels.data.length; alpha += 4) {
            if (pixels.data[alpha] < this.solidAlpha) pixels.data[alpha] = 0;
        }
        brush.putImageData(pixels, 0, 0);
        return canvas;
    }

    tinted(drawing, width, height, prepareBrush) {
        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        const brush = canvas.getContext('2d');
        brush.drawImage(drawing, 0, 0);
        prepareBrush(brush);
        brush.fillRect(0, 0, width, height);
        return canvas;
    }

    createShading(brush, width, height) {
        const shading = brush.createLinearGradient(width * 0.75, 0, width * 0.3, height);
        shading.addColorStop(0, this.lightColor);
        shading.addColorStop(0.45, 'rgba(0, 0, 0, 0)');
        shading.addColorStop(1, this.shadeColor);
        return shading;
    }
}
