package terratest

import (
	"context"
	"fmt"
	"net"
	"testing"
	"time"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/yandex-cloud/go-genproto/yandex/cloud/compute/v1"
	ycsdk "github.com/yandex-cloud/go-sdk"
	"github.com/yandex-cloud/go-sdk/iamkey"
)

func TestVirtualMachineAvailability(t *testing.T) {
	// Опции Terraform
	terraformOptions := &terraform.Options{
		TerraformDir: "..",
		NoColor:      true,
	}

	// Инициализация и применение Terraform (state в GitLab, поэтому повторный apply — no-op)
	terraform.InitAndApply(t, terraformOptions)

	// Получение выходных данных
	folderID := terraform.Output(t, terraformOptions, "folder_id")
	vmDevName := terraform.Output(t, terraformOptions, "vm_dev_name")
	vmDevAddress := terraform.Output(t, terraformOptions, "vm_dev_address")
	vmProdName := terraform.Output(t, terraformOptions, "vm_prod_name")
	vmProdAddress := terraform.Output(t, terraformOptions, "vm_prod_address")

	// Проверка имен ВМ
	assert.Equal(t, "vm-dev", vmDevName, "Dev VM name does not match")
	assert.Equal(t, "vm-prod", vmProdName, "Prod VM name does not match")

	// Проверка, что IP-адреса не пустые
	assert.NotEmpty(t, vmDevAddress, "Dev VM address should not be empty")
	assert.NotEmpty(t, vmProdAddress, "Prod VM address should not be empty")

	// Инициализация Yandex Cloud SDK для проверки существования ВМ
	ctx := context.Background()
	yc, err := ycsdk.Build(ctx, ycsdk.Config{
		Credentials: getYCToken(t),
	})
	if err != nil {
		t.Fatalf("Failed to initialize Yandex Cloud SDK: %v", err)
	}

	// Проверка существования ВМ
	instances, err := yc.Compute().Instance().List(ctx, &compute.ListInstancesRequest{
		FolderId: folderID,
	})
	if err != nil {
		t.Fatalf("Failed to list instances: %v", err)
	}

	vmDevFound := false
	vmProdFound := false
	for _, instance := range instances.Instances {
		if instance.Name == vmDevName {
			vmDevFound = true
		}
		if instance.Name == vmProdName {
			vmProdFound = true
		}
	}
	assert.True(t, vmDevFound, "Dev VM not found in Yandex Cloud")
	assert.True(t, vmProdFound, "Prod VM not found in Yandex Cloud")

	// Проверка доступности IP-адресов (TCP 22, т.к. ICMP закрыт группой безопасности)
	err = pingAddress(vmDevAddress)
	assert.NoError(t, err, "Failed to ping Dev VM at %s", vmDevAddress)

	err = pingAddress(vmProdAddress)
	assert.NoError(t, err, "Failed to ping Prod VM at %s", vmProdAddress)
}

// Получение учётных данных сервисного аккаунта из authorized_key.json
func getYCToken(t *testing.T) ycsdk.Credentials {
	key, err := iamkey.ReadFromJSONFile("../authorized_key.json")
	if err != nil {
		t.Fatalf("Failed to read authorized_key.json: %v", err)
	}

	credentials, err := ycsdk.ServiceAccountKey(key)
	if err != nil {
		t.Fatalf("Failed to get credentials: %v", err)
	}
	return credentials
}

// Проверка доступности адреса через TCP-соединение на 22 порт
func pingAddress(address string) error {
	var lastErr error
	// Несколько попыток: сразу после создания ВМ sshd может ещё не подняться
	for attempt := 0; attempt < 12; attempt++ {
		conn, err := net.DialTimeout("tcp", net.JoinHostPort(address, "22"), 5*time.Second)
		if err == nil {
			conn.Close()
			return nil
		}
		lastErr = err
		time.Sleep(10 * time.Second)
	}
	return fmt.Errorf("failed to connect to %s: %v", address, lastErr)
}
