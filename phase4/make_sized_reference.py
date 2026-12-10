"""Build schematic reference for the rounded 7 um and 16 um NAND cells."""
from pathlib import Path

source = Path('../phase2/full_adder_cmos.spice').read_text()
start = source.index('.subckt NAND2 ')
end = source.index('.ends NAND2', start) + len('.ends NAND2')
gate = source[start:end]
variants = []
for name, width in [('NAND2_U6', '7u'), ('NAND2_U8', '16u')]:
    variants.append(gate.replace('NAND2', name).replace('W={WP}', 'W=' + width).replace('W={WN}', 'W=' + width))
source = source[:end] + '\n\n' + '\n\n'.join(variants) + source[end:]
source = source.replace('XU6 P NPCI NP_NPCI VDD GND NAND2', 'XU6 P NPCI NP_NPCI VDD GND NAND2_U6')
source = source.replace('XU8 NP_NPCI NCI_NPCI S VDD GND NAND2', 'XU8 NP_NPCI NCI_NPCI S VDD GND NAND2_U8')
Path('rc_work/full_adder_sized_ref.spice').write_text(source)
