const vampireGame = new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#150a0e',
    render: { mipmapFilter: 'LINEAR_MIPMAP_LINEAR' },
    scene: [TitleScene, MapScene, VampireMapScene, FightScene, VampireFightScene]
});
vampireGame.registry.set('revealVampire', document.body.dataset.revealVampire === 'true');
