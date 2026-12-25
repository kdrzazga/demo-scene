new Phaser.Game({
    type: Phaser.AUTO,
    parent: 'game',
    width: 1280,
    height: 720,
    backgroundColor: '#0d0906',
    scale: { mode: Phaser.Scale.FIT, autoCenter: Phaser.Scale.CENTER_BOTH },
    scene: [
        EndingsMenuScene, TitleScene, TavernScene, CastleScene, CastleFightScene, EntranceScene, ReserveScene,
        ChamberScene, BattleScene, DragonScene, EndingScene
    ]
});
