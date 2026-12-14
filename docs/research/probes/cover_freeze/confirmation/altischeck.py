"""Use the same observers on the four middle Altis rotations."""
from observe import *
if __name__=='__main__':
    original=replay.replay
    def terrain(world,panel,rotations,dest):
        return original("Altis",panel,rotations,"observed-altis")
    with patch.object(replay,'replay',terrain):
        observe('suddenOn',range(3,7))
