// Static register image for standard frontdoor sequences. The existing
// transaction predictor retains responsibility for mailbox and RUN timing.
class thermo5_axil_image_reg extends uvm_reg;
  `uvm_object_utils(thermo5_axil_image_reg)

  function new(string name="thermo5_axil_image_reg");
    super.new(name,32,UVM_NO_COVERAGE);
  endfunction

  function void build(int width, string access_policy, bit [31:0] reset_value);
    if (width==32 && access_policy=="RW") begin
      for (int byte_index=0;byte_index<4;byte_index++)
        add_image_field($sformatf("byte_%0d",byte_index),8,8*byte_index,access_policy,
                  (reset_value >> (8*byte_index)) & 32'hff,0);
    end else begin
      add_image_field("value",width,0,access_policy,reset_value,0);
    end
  endfunction

  function void add_image_field(string name, int width, int lsb, string access_policy,
                          bit [31:0] reset_value, bit is_volatile);
    uvm_reg_field image_field=uvm_reg_field::type_id::create(name);
    image_field.configure(this,width,lsb,access_policy,is_volatile,reset_value,1,0,1);
  endfunction
endclass

class thermo5_axil_regmodel extends uvm_reg_block;
  `uvm_object_utils(thermo5_axil_regmodel)
  thermo5_axil_image_reg control_reg, status_reg, id_reg, taps_reg, coefficient[12];

  function new(string name="thermo5_axil_regmodel");
    super.new(name,UVM_NO_COVERAGE);
  endfunction

  function thermo5_axil_image_reg add_image_register(string name, int address,
                                                   int width, string access_policy,
                                                   bit [31:0] reset_value);
    thermo5_axil_image_reg image_reg;
    image_reg=thermo5_axil_image_reg::type_id::create(name);
    image_reg.configure(this);
    image_reg.build(width,access_policy,reset_value);
    default_map.add_reg(image_reg,uvm_reg_addr_t'(address),access_policy);
    return image_reg;
  endfunction

  function void build();
    default_map=create_map("axil_map",0,4,UVM_LITTLE_ENDIAN,1);
    control_reg=thermo5_axil_image_reg::type_id::create("CONTROL");
    control_reg.configure(this);
    control_reg.add_image_field("run",1,0,"RW",0,0);
    control_reg.add_image_field("commit",1,1,"WO",0,1);
    default_map.add_reg(control_reg,'h00,"RW");
    status_reg=thermo5_axil_image_reg::type_id::create("STATUS");
    status_reg.configure(this);
    status_reg.add_image_field("busy",1,0,"RO",0,1);
    status_reg.add_image_field("done",1,1,"W1C",0,1);
    status_reg.add_image_field("error",1,2,"W1C",0,1);
    status_reg.add_image_field("run_active",1,3,"RO",0,1);
    status_reg.add_image_field("draining",1,4,"RO",0,1);
    default_map.add_reg(status_reg,'h04,"RW");
    id_reg=add_image_register("IP_ID",'h0c,32,"RO",'h5448_3501);
    taps_reg=add_image_register("TAPS",'h08,3,"RW",1);
    foreach (coefficient[index])
      coefficient[index]=add_image_register($sformatf("COEFF_%02h",'h10+4*index),
                                               'h10+4*index,32,"RW",
                                               index==0 ? 'h4000 : 0);
    lock_model();
  endfunction
endclass

class thermo5_axil_reg_adapter extends uvm_reg_adapter;
  `uvm_object_utils(thermo5_axil_reg_adapter)

  function new(string name="thermo5_axil_reg_adapter");
    super.new(name);
    supports_byte_enable=1;
    provides_responses=0;
  endfunction

  virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
    thermo5_axil_item item=thermo5_axil_item::type_id::create("ral_access");
    item.is_write=rw.kind==UVM_WRITE;
    item.addr=rw.addr[7:0];
    item.data=rw.data[31:0];
    item.strb=rw.byte_en[3:0];
    return item;
  endfunction

  virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
    thermo5_axil_item item;
    if (!$cast(item,bus_item))
      `uvm_fatal("AXIL_RAL_TYPE","Register adapter received an unexpected bus item")
    rw.kind=item.is_write ? UVM_WRITE : UVM_READ;
    rw.addr=uvm_reg_addr_t'(item.addr);
    rw.data=item.is_write ? item.data : item.rdata;
    rw.byte_en=item.is_write ? uvm_reg_byte_en_t'(item.strb) : '1;
    rw.status=item.resp==0 ? UVM_IS_OK : UVM_NOT_OK;
  endfunction
endclass

// UVM 1.1's predictor may still predict a response marked UVM_NOT_OK.
class thermo5_axil_success_predictor extends uvm_reg_predictor #(thermo5_axil_item);
  `uvm_component_utils(thermo5_axil_success_predictor)
  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction
  virtual function void write(thermo5_axil_item tr);
    if (tr.resp==0) super.write(tr);
  endfunction
endclass
