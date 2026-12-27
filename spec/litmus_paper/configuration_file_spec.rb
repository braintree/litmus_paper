require 'spec_helper'

describe LitmusPaper::ConfigurationFile do
  describe "evaluate" do
    it "configures a service" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
    end

    it "configures a service via yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
    end

    it "configures the port to listen on" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_CONFIG)
      config = config_file.evaluate
      config.port.should == 9293
    end

    it "configures the port to listen on via yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_CONFIG)
      config = config_file.evaluate
      config.port.should == 9293
    end

    it "configures the data directory" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_CONFIG)
      config = config_file.evaluate
      config.data_directory.should == "/tmp/litmus_paper"
    end

    it "configures the data directory via yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_CONFIG)
      config = config_file.evaluate
      config.data_directory.should == "/tmp/litmus_paper"
    end

    it "configures the cache_location" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_CONFIG)
      config = config_file.evaluate
      config.cache_location.should == "/tmp/litmus_paper_cache"
    end

    it "configures the cache_location via yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_CONFIG)
      config = config_file.evaluate
      config.cache_location.should == "/tmp/litmus_paper_cache"
    end

    it "configures the cache_ttl" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_CONFIG)
      config = config_file.evaluate
      config.cache_ttl.should == -1
    end

    it "configures the cache_ttl via yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_CONFIG)
      config = config_file.evaluate
      config.cache_ttl.should == -1
    end
  end

  describe "yaml checks and dependencies" do
    def service_from_yaml(yaml)
      Tempfile.create(['litmus', '.yaml']) do |file|
        file.write(yaml)
        file.flush
        LitmusPaper::ConfigurationFile.new(file.path).evaluate.services['test']
      end
    end

    it "configures a haproxy_backends_health check" do
      service = service_from_yaml(<<-YAML)
services:
  test:
    checks:
      - type: haproxy_backends_health
        weight: 100
        domain_socket: /tmp/haproxy.sock
        cluster: my_cluster
      YAML

      check = service.instance_variable_get(:@checks).first
      check.should be_a(LitmusPaper::Metric::HaproxyBackendsHealth)
      check.instance_variable_get(:@domain_socket).should == '/tmp/haproxy.sock'
      check.instance_variable_get(:@cluster).should == 'my_cluster'
    end

    it "configures script and tcp dependencies" do
      service = service_from_yaml(<<-YAML)
services:
  test:
    dependencies:
      - type: script
        command: /bin/true
        timeout: 3
      - type: tcp
        ip: 127.0.0.1
        port: 3333
      YAML

      script, tcp = service.instance_variable_get(:@dependencies)
      script.should be_a(LitmusPaper::Dependency::Script)
      script.should be_available
      tcp.should be_a(LitmusPaper::Dependency::TCP)
      tcp.instance_variable_get(:@port).should == 3333
    end
  end

  describe "include_files" do
    it "configures a dir glob of services" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
    end

    it "configures a dir glob of services in yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
    end

    it "configures a dir glob of mixed services" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_MIXED_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
      config.services.has_key?('passing_test').should == true
    end

    it "defaults configuration options" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
      config.port.should == 9292
      config.data_directory.should == "/etc/litmus"
    end

    it "defaults configuration options in yaml" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_YAML_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
      config.port.should == 9292
      config.data_directory.should == "/etc/litmus"
    end

    it "defaults configuration options in mixed dir" do
      config_file = LitmusPaper::ConfigurationFile.new(TEST_MIXED_D_CONFIG)
      config = config_file.evaluate
      config.services.has_key?('test').should == true
      config.port.should == 9292
      config.data_directory.should == "/etc/litmus"
    end
  end
end
