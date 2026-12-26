class Vignette {
    constructor(scene, { top, bottom, depth }) {
        this.textureKey = 'vignette';
        this.textureWidth = 640;
        this.textureHeight = 256;
        this.darkness = 0.62;
        this.createTexture(scene.textures);
        scene.add.image(0, top, this.textureKey).setOrigin(0).setDisplaySize(1280, bottom - top).setDepth(depth);
    }

    createTexture(textures) {
        if (textures.exists(this.textureKey)) return;
        const texture = textures.createCanvas(this.textureKey, this.textureWidth, this.textureHeight);
        const context = texture.getContext();
        const radius = this.textureWidth / 2;
        const shadow = context.createRadialGradient(0, 0, radius * 0.55, 0, 0, radius * 1.3);
        shadow.addColorStop(0, 'rgba(4, 6, 10, 0)');
        shadow.addColorStop(1, `rgba(4, 6, 10, ${this.darkness})`);
        context.translate(this.textureWidth / 2, this.textureHeight / 2);
        context.scale(1, this.textureHeight / this.textureWidth);
        context.fillStyle = shadow;
        context.fillRect(-radius, -radius, this.textureWidth, this.textureWidth);
        texture.refresh();
    }
}
