# Create a disposable design library using the matching 9-metal tech and RVT NDM.
set pdk $::env(V21_PDK)
set out $::env(V21_PHYSICAL_OUT)
set tech $pdk/full/tech/N28_PRTF_Syn_v1d5a/tsmcn28_9lm4X2Y2RUTRDL.tf
set ref $pdk/full/ndm/tcbn28hpcplusbwp7t40p140.ndm
create_lib -technology $tech -ref_libs [list $ref] $out/readiness.ndm
report_ref_libs
read_parasitic_tech -tlup $pdk/rc/cln28hpc+_1p09m+ut-alrdl_4x2y2r_typical.tluplus -name typical
puts "V21_TLUP_READ_COMPLETE"
puts [get_object_name [get_site_defs]]
puts V21_PHYSICAL_LIBRARY_READY
exit
