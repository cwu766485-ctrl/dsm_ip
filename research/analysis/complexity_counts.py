"""THEORETICAL operation/slot numbers in sharing_cost_model.md."""
for g in (2,4,8,16,32):
    m=32//g
    d,e=g.bit_length()-1,m.bit_length()-1
    def scan_ops(n):
        return n*(n.bit_length()-1)-n+1
    a=m*scan_ops(g)+scan_ops(m)+(m-1)*g
    r=32*(d+e+int(m>1))+m*e
    print(g,a,4*17*a,4*17*r,4*((15+7)*a+17*32),4*((15+7)*r+17*32),
          (15+4*(16+7))*a+4*2*17*32,(15+4*(16+7))*r+4*2*17*32)
